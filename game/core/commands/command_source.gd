class_name CommandSource
extends RefCounted
## Base for anything that produces commands for one actor in one slot: PlayerController (keyboard/mouse),
## a scripted test driver, a network peer, an NPC brain (slot -1).
## A player's slot has ONE counter, the slot's own row (PlayerSlots last_client_seq): the pages of the pack, the bench and the
## market send for the same slot. This source used to count for itself: after one thing put on from the pack in the inn the bus
## refused every command that came after, and he could not walk or talk until he loaded again (playtest 3, A9).

var bus: CommandBus
var actor_id: int
var slot: int
var _seq := 0


func _init(p_bus: CommandBus, p_actor: int, p_slot: int = -1) -> void:
	bus = p_bus
	actor_id = p_actor
	slot = p_slot


func send(op: StringName, args: Dictionary = {}) -> String:
	if slot < 0:
		_seq += 1
		return bus.submit(GameCommand.make(actor_id, op, args, slot, 0))
	var next := int(bus.slots.row(slot).get("last_client_seq", 0)) + 1
	var why := bus.submit(GameCommand.make(actor_id, op, args, slot, next))
	if why == "":
		_seq = next
	return why


func seq() -> int:
	return _seq
