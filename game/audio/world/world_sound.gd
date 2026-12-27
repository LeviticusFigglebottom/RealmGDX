class_name WorldSound
extends Node
## The world's own sound: reads where the listener is (SoundFacts) and gives it to the layers, each a file of its own:
##   places  game/audio/world/places_voice.gd   beds, wind, water, birds, weather, rooms and their echo
##   fires   game/audio/world/fires_voice.gd    hearths, forges and campfires where they burn
##   people  game/audio/world/people_voice.gd   steps, doors, tools, crowds, bells, horns, blows
##   voices  game/audio/world/folk_voices.gd    who says something in passing, in the voice of his people
##   score   game/audio/world/score_voice.gd    the music
##   mix     game/audio/world/mix_desk.gd       who gives way to whom; it is called last
## A layer is a Node with `setup(ws: WorldSound)` and `tick(dt: float, f: SoundFacts)` (every frame; `f` is new
## FACTS_HZ times a second). LivingValley mounts this after its SoundBank. A layer may not be there: it is left out.
##
## In play it is on; headless it is off, since nobody listens, unless REALM_WORLD_SOUND=1 (the gauge and the tests).

const FACTS_HZ := 5.0
const LAYERS := {
	&"places": "res://audio/world/places_voice.gd",
	&"fires": "res://audio/world/fires_voice.gd",
	&"people": "res://audio/world/people_voice.gd",
	&"voices": "res://audio/world/folk_voices.gd",
	&"score": "res://audio/world/score_voice.gd",
	&"mix": "res://audio/world/mix_desk.gd",
}

var host: Node = null                  # LivingValley; null in a test that sets `facts` itself
var bank: SoundBank = null
var bridge: WorldAudioBridge = null
var seed_val := 1
var facts := SoundFacts.new(0)
var conductor: VoiceConductor = VoiceConductor.new()
var layers: Dictionary = {}            # StringName -> Node
var _wait := 0.0


static func on() -> bool:
	var env := OS.get_environment("REALM_WORLD_SOUND")
	return env == "1" or (env != "0" and DisplayServer.get_name() != "headless")


static func of(p_host: Node) -> WorldSound:
	return p_host.get_node_or_null(^"WorldSound") as WorldSound if p_host != null and is_instance_valid(p_host) else null


## Makes it under `p_host` (or answers the one that is there; null when switched off). `only`: these layers and no other.
static func mount(p_host: Node, p_bank: SoundBank, p_bridge: WorldAudioBridge, p_seed: int, slot := 0, only: Array[StringName] = []) -> WorldSound:
	var ws := of(p_host)
	if ws != null or not on():
		return ws
	ws = WorldSound.new()
	ws.name = "WorldSound"
	ws.host = p_host
	ws.bank = p_bank
	ws.bridge = p_bridge
	ws.seed_val = p_seed
	ws.facts = SoundFacts.new(slot)
	ws.conductor = VoiceConductor.new()
	if p_bank != null:
		p_bank.voice_conductor = ws.conductor
		p_bank._owns_conductor = false
	p_host.add_child(ws)
	for key: StringName in LAYERS:
		if only.is_empty() or only.has(key):
			ws.add_layer(key)
	return ws


## One more layer, kept in the order of LAYERS (the mix is called last). A scene that has its bank and its bridge only
## after its first frames (the inn, the Vault) brings the people then.
func add_layer(key: StringName) -> Node:
	if layers.has(key) or not ResourceLoader.exists(LAYERS[key]):
		return layer(key)
	var made := (load(LAYERS[key]) as GDScript).new() as Node
	made.name = String(key)
	add_child(made)
	layers[key] = made
	var sorted := {}
	for k: StringName in LAYERS:
		if layers.has(k):
			sorted[k] = layers[k]
	layers = sorted
	made.call(&"setup", self)
	return made


## The game says that something befell at `pos` (INF: where he stands) that is heard: "wedding", "death", "feast", "alarm",
## "cheer", "door:locked", "door:open" ... One line at the place it happens; nothing without this node or its people.
static func tell(p_host: Node, what: String, pos: Vector3) -> void:
	var ws := of(p_host)
	var who := ws.layer(&"people") if ws != null else null
	if who != null:
		who.call(&"hear", what, pos)


## Somebody of a scene says a line over his head: a mutter in his people's voice under it (FolkVoices.utter). `from`: a node
## anywhere below the scene that has a WorldSound. The words are shown by whoever shows them.
static func utter(from: Node, who: Dictionary, line: String, at: Vector3, urgent := false) -> void:
	var n := from
	while n != null:
		var ws := of(n)
		if ws != null:
			var v := ws.layer(&"voices") as FolkVoices
			if v != null:
				v.utter(who, line, at, urgent)
			return
		n = n.get_parent()


## The scene's WorldHudOrchestrator, which owns the older music and the older beds. Each scene keeps it under its own name:
## LivingValley, the inn, the Vault. A scene that is missing here plays two musics and birds under ground.
const HUD_NAMES: Array[StringName] = [&"hud_orchestrator", &"world_hud", &"vault_hud"]

func hud() -> Object:
	var h: Node = host if host != null and is_instance_valid(host) else get_parent()
	for key: StringName in HUD_NAMES:
		var v: Variant = h.get(key) if h != null else null
		if v is Object and is_instance_valid(v):
			return v as Object
	return null


func layer(key: StringName) -> Node:
	return layers.get(key, null) as Node


func _process(dt: float) -> void:
	step(dt)


## One frame (tests call it with their own dt).
func step(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0:
		_wait = 1.0 / FACTS_HZ
		if host != null and host.get(&"player_actor") != null:
			facts.read(host, 1.0 / FACTS_HZ)
	if conductor != null:
		conductor.advance(dt, facts.talking)
	for key: StringName in layers:
		(layers[key] as Node).call(&"tick", dt, facts)
