class_name ActorHost
extends Node
## The host side of a Bubble for rig actors (M2): owns the PlayerSlot table, the CommandBus and the shared
## CombatDeeds, and steps everything in one fixed order every physics frame:
##   1. every local PlayerController polls its input -> commands (and scripted sources send theirs),
##   2. the bus flushes (sorted (arrival, slot, client_seq)) -> each command runs on its actor,
##   3. every actor ticks, in actor_id order.
## So two players (or a player and a network peer) never depend on scene-tree order. The integrator can
## use this node as is, or reproduce the three steps in the world's own Bubble.

var slots := PlayerSlots.new()
var bus: CommandBus
var deeds := CombatDeeds.new()
var actors: Array[RigActor] = []
var controllers: Array[PlayerController] = []
var scripted: Array[Callable] = []    # Callable(frame: int, dt: float) -> void, run in step 1 (tests, replays)
var frame := 0
var paused := false


func _init() -> void:
	bus = CommandBus.new(slots)
	deeds.slot_of = func(id: int) -> int: return slots.slot_of(id)


## Adds an actor to the Bubble: it ticks under the host and executes the bus's commands for its id.
func add_actor(a: RigActor) -> void:
	a.standalone = false
	a.deeds = deeds
	actors.append(a)
	actors.sort_custom(func(x: RigActor, y: RigActor) -> bool: return x.actor_id < y.actor_id)
	bus.register_actor(a.actor_id, a.execute)
	if a is NpcDummy:
		(a as NpcDummy).source = CommandSource.new(bus, a.actor_id, -1)


func remove_actor(a: RigActor) -> void:
	actors.erase(a)
	bus.unregister_actor(a.actor_id)


## Joins a player: a slot for the actor's id (slot 0 = host). Returns the slot.
func join_player(a: RigActor, want_slot := -1) -> int:
	if not a in actors:
		add_actor(a)
	var s := slots.join(a.actor_id, frame, want_slot)
	a.slot = s
	return s


func leave_player(s: int) -> void:
	var id := slots.person_of(s)
	slots.leave(s)
	for a in actors:
		if a.actor_id == id:
			a.slot = -1


## A local controller (keyboard / mouse) for slot `s`; `cameras` = false for a headless input source.
func add_controller(a: RigActor, s: int, cameras := true, prefs := {}) -> PlayerController:
	var pc := PlayerController.new()
	pc.cameras = cameras
	pc.hosted = true
	add_child(pc)
	pc.attach(a, bus, s, prefs)
	controllers.append(pc)
	return pc


## A command source for slot `s` (scripted input: tests, replays, a network peer's stream).
func source_for(s: int) -> CommandSource:
	return CommandSource.new(bus, slots.person_of(s), s)


func _physics_process(delta: float) -> void:
	if not paused:
		step(delta)


func step(dt: float) -> void:
	frame += 1
	for pc in controllers:
		if is_instance_valid(pc) and is_instance_valid(pc.actor):
			pc.poll(dt)
	for f in scripted:
		f.call(frame, dt)
	bus.step(frame)
	for a in actors:
		if is_instance_valid(a):
			a.tick(dt)


## A deterministic hash of every actor's quantised state (the two-player gate).
func state_hash() -> int:
	var h := []
	for a in actors:
		h.append(a.state_hash())
	return hash(h)
