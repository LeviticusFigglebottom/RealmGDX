extends RefCounted
## Shared helpers for magic tests: the matter fixture (cottage + yard) plus MagicSystem, a command bus
## with player slots (casts are GameCommands, MULTIPLAYER_READY rule 2), and a fixed 30 Hz loop.

const FX := preload("res://matter/tests/fixture.gd")

var fx
var magic: MagicSystem
var bus: CommandBus
var slots: PlayerSlots
var seq := {}            # actor -> client_seq
var checks := 0
var fails := 0
var lines: PackedStringArray = []


func setup(registry: MatterRegistry = null, data: MagicData = null) -> void:
	fx = FX.new()
	fx.build(registry)
	fx.deeds.watch_harm(fx.actors)
	magic = MagicSystem.new(data if data != null else MagicData.new().load_all(), fx.region, fx.actors, fx.deeds)
	slots = PlayerSlots.new()
	bus = CommandBus.new(slots)


## A body in the yard; players also join a slot and route casts through the bus.
func body(id: int, pos: Vector3, player := false, info := {}) -> void:
	fx.actors.register(id, pos, info)
	if player:
		slots.join(id)
	bus.register_actor(id, func(c: GameCommand) -> void: magic.execute(c))


func cast(actor: int, spell: String, args := {}) -> void:
	var a := args.duplicate()
	a.spell = spell
	var s := slots.slot_of(actor)
	var n := int(seq.get(actor, 0)) + 1
	seq[actor] = n
	var why := bus.submit(GameCommand.make(actor, &"cast", a, s, n if s >= 0 else 0))
	if why != "":
		push_error("cast rejected: " + why)
	bus.flush()


func run(n: int) -> Array:
	return fx.run(n, func(_k: int) -> void: magic.tick(1.0 / 30.0))


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	var l := ("ok   " if c else "FAIL ") + what
	lines.append(l)
	print(l)


func harm_by(target: int) -> Dictionary:
	var b: Dictionary = fx.actors.body(target)
	return b.get("damage_by", {})
