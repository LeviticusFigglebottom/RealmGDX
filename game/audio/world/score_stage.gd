class_name ScoreStage
extends Node
## The score where there is no valley: the inn (scenes/inn) and the Sunken Vault (scenes/dungeon) are scenes of their own.
## It mounts a WorldSound with the score and the mix, the people's layer (steps, blows, doors) as soon as the scene has its
## bank and its bridge, tells it the few facts such a place has, and brings the people who play. The rooms' own beds stay
## DungeonAudio's: the places' layer is not mounted here. The bed the HUD's acoustics make by formula (a meadow with its
## birds, a hearth) is silent here, as LivingValley has it, and no caption tells of what this scene does not play. Who plays:
## in the inn whoever has "strum" for what he does and sits at it. The inn has no other music.

var host: Node3D = null
var ws: WorldSound = null
var _in := 0.0
var _on_bridge: RigActor = null           # the hero whose steps the Vault's bridge hears


## Called by Dungeon._build_audio (the inn is made from it). Null where nobody listens (WorldSound.on).
static func mount(p_host: Node3D, p_seed: int) -> ScoreStage:
	if not WorldSound.on():
		return null
	var bank: Variant = p_host.get(&"sound_bank")
	var made := WorldSound.mount(p_host, bank as SoundBank if bank is SoundBank else null, null, p_seed, 0, [&"voices", &"score", &"mix"])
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


## What of the environment's captions has its sound here: DungeonAudio's drips in the Vault, the hearth in the inn.
func hears(key: StringName) -> bool:
	return key == (&"cavern_drips" if ws.facts.vault else &"hearth_crackle")


func _hush_old_bed() -> void:
	var hud: Object = ws.hud()
	var a: Variant = hud.get(&"acoustics_director") if hud != null else null
	if a is SpatialAcousticsDirector and is_instance_valid(a) and not (a as SpatialAcousticsDirector).heard_fn.is_valid():
		(a as SpatialAcousticsDirector).set_live_synth_muted(true)
		(a as SpatialAcousticsDirector).heard_fn = hears


## The Vault has no bank and no bridge of its own: CombatFeelHooks asked the fight for one and found none, so neither his
## steps nor a blow were heard there. Made here, with the hero on it (he comes after the fight, and may be another later).
func _bridge_the_vault(vf: VaultFight) -> void:
	if vf.audio_bridge == null:
		var bank := SoundBank.new()
		bank.name = "SoundBank"
		add_child(bank)
		bank.setup()
		bank.warm()
		var br := WorldAudioBridge.new()
		br.name = "WorldAudioBridge"
		add_child(br)
		br.setup(bank, null, ws.facts.slot, ws.seed_val)
		vf.audio_bridge = br
	var hero := vf.player_actor
	if hero != null and is_instance_valid(hero) and hero != _on_bridge:
		_on_bridge = hero
		vf.audio_bridge.attach_actor(hero, "humanoid", "flesh")


func _people() -> void:
	var vf: Variant = host.get(&"vault_fight")
	if vf is VaultFight and is_instance_valid(vf):
		_bridge_the_vault(vf)
	if ws.layer(&"people") != null:
		return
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
	_hush_old_bed()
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
		_count_guests(npcs)
		for id: Variant in npcs:
			var key := "inn:%s" % id
			if not score.players.musicians.has(key):
				score.players.add(key, _hands.bind(weakref(npcs[id] as Object), weakref(bubble as Object)))
	var vf: Variant = host.get(&"vault_fight")
	if vf is VaultFight and is_instance_valid(vf):
		var foes := (vf as VaultFight).bestiary
		f.in_fight = foes != null and is_instance_valid(foes) and foes.is_player_in_combat(f.slot)
		var hero := (vf as VaultFight).player_actor
		f._weigh_fight(SoundFacts._on_him(foes, f.slot) if f.in_fight else 0.0, hero)
		f.down = hero != null and is_instance_valid(hero) and hero.is_down()


## The inn's bed is a dozen people talking, whoever is there: it follows the number of guests, down to a last few in the
## night, and is all but gone in an empty room.
static func murmur(guests: int) -> float:
	return db_to_linear(clampf(10.0 * log(guests / 8.0) / log(10.0), -14.0, 2.0)) if guests > 0 else 0.03


func _count_guests(npcs: Dictionary) -> void:
	var n := 0
	for id: Variant in npcs:
		var a := npcs[id] as RigActor
		n += 1 if a != null and is_instance_valid(a) and a.call(&"is_present") == true and not a.is_down() else 0
	var rooms: Variant = host.get(&"_audio")
	if rooms is DungeonAudio:
		(rooms as DungeonAudio).bed_gain[&"amb_inn"] = murmur(n)


## Where he sits and whether he plays now: he must be at his place, with the lute, on his feet or his bench, and not
## talking with somebody.
static func _hands(ref: WeakRef, room: WeakRef) -> Dictionary:
	var n := ref.get_ref() as RigActor                      # an InnNpc (scenes/inn/inn_npc.gd)
	if n == null or not n.is_inside_tree():
		return {"pos": Vector3.ZERO, "plays": false}
	var b: Object = room.get_ref()
	var store := b.get(&"store") as PersonStore if b != null else null
	var sex := int((store.persons.get(n.actor_id, {}) as Dictionary).get("sex", 1)) if store != null else 1
	return {"pos": n.global_position, "sings": "woman" if sex == 0 else "man", "name": store.first_name(n.actor_id) if store != null else "", "plays": n.call(&"is_present") == true and StringName(n.get(&"seat_action")) == &"strum"
		and StringName(n.get(&"mode")) in [&"seat", &"stand"] and not n.is_down()}
