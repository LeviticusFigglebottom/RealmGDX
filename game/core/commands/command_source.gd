class_name CommandSource
extends RefCounted
## Base for anything that produces commands for one actor in one slot: PlayerController (keyboard/mouse),
## a scripted test driver, a network peer, an NPC brain (slot -1). Owns the client_seq counter.

var bus: CommandBus
var actor_id: int
var slot: int
var _seq := 0


func _init(p_bus: CommandBus, p_actor: int, p_slot: int = -1) -> void:
	bus = p_bus
	actor_id = p_actor
	slot = p_slot


func send(op: StringName, args: Dictionary = {}) -> String:
	_seq += 1
	var c := GameCommand.make(actor_id, op, args, slot, _seq if slot >= 0 else 0)
	var why := bus.submit(c)
	if why != "" and slot >= 0:
		_seq -= 1          # rejected commands do not consume a seq (the slot's last_client_seq did not move)
	return why


func seq() -> int:
	return _seq
