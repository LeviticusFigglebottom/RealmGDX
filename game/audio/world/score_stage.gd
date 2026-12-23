class_name ScoreStage
extends Node
## The score where there is no valley: the inn (scenes/inn) and the Sunken Vault (scenes/dungeon) are scenes of their own.
## It mounts a WorldSound with the score and the mix, the people's layer (steps, blows, doors) as soon as the scene has its
## bank and its bridge, tells it the few facts such a place has, and brings the people who play. The rooms' own beds stay
## DungeonAudio's: the places' layer is not mounted here.
## in the inn whoever has "strum" for what he does and sits at it. The inn has no other music.

var host: Node3D = null
var ws: WorldSound = null
var _in := 0.0


## Called by Dungeon._build_audio (the inn is made from it). Null where nobody listens (WorldSound.on).
static func mount(p_host: Node3D, p_seed: int) -> ScoreStage:
	if not WorldSound.on():
		return null
	var bank: Variant = p_host.get(&"sound_bank")
	var made := WorldSound.mount(p_host, bank as SoundBank if bank is SoundBank else null, null, p_seed, 0, [&"score", &"mix"])
	if made == null:
		return null
	made.host = null                                      # nobody reads a valley here: this node sets the facts
	var s := ScoreStage.new()
	s.name = "ScoreStage"
	s.host = p_host
	s.ws = made
	p_host.add_child(s)
	return s


func _process(dt: float) -> void:
	_in -= dt
	if _in <= 0.0:
		_in = 0.2
		read()


func _people() -> void:
	if ws.layer(&"people") != null:
		return
	var vf: Variant = host.get(&"vault_fight")
	var br: Variant = (vf as VaultFight).audio_bridge if vf is VaultFight and is_instance_valid(vf) else host.get(&"audio_bridge")
	if br is WorldAudioBridge and is_instance_valid(br) and (br as WorldAudioBridge).sound_bank != null:
		ws.bridge = br
		ws.bank = ws.bridge.sound_bank
		ws.add_layer(&"people")


func read() -> void:
	var f := ws.facts
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	_people()
	f.pos = host.call(&"player_position")
	f.paused = host.get_tree().paused
	var bubble: Variant = host.get(&"bubble")               # InnBubble: the inn's people
	var inn := &"bubble" in host
	f.vault = not inn
	f.place = SoundFacts.DUNGEON if f.vault else SoundFacts.INSIDE
	f.dungeon_kind = "vault" if f.vault else ""
	var score := ws.layer(&"score") as ScoreVoice
	if bubble is Object and is_instance_valid(bubble):
		if ws.bank == null and host.get(&"sound_bank") is SoundBank:
			ws.bank = host.get(&"sound_bank")               # the inn makes its bank after its audio
		var npcs: Dictionary = (bubble as Object).get(&"npcs")
		for id: Variant in npcs:
			var key := "inn:%s" % id
			if not score.players.musicians.has(key):
				score.players.add(key, _hands.bind(weakref(npcs[id] as Object)))
	var vf: Variant = host.get(&"vault_fight")
	if vf is VaultFight and is_instance_valid(vf):
		var foes := (vf as VaultFight).bestiary
		f.in_fight = foes != null and is_instance_valid(foes) and foes.is_player_in_combat(f.slot)
		var hero := (vf as VaultFight).player_actor
		f.down = hero != null and is_instance_valid(hero) and hero.is_down()


## Where he sits and whether he plays now: he must be at his place, with the lute, on his feet or his bench, and not
## talking with somebody.
static func _hands(ref: WeakRef) -> Dictionary:
	var n := ref.get_ref() as RigActor                      # an InnNpc (scenes/inn/inn_npc.gd)
	if n == null or not n.is_inside_tree():
		return {"pos": Vector3.ZERO, "plays": false}
	return {"pos": n.global_position, "plays": n.call(&"is_present") == true and StringName(n.get(&"seat_action")) == &"strum"
		and StringName(n.get(&"mode")) in [&"seat", &"stand"] and not n.is_down()}
