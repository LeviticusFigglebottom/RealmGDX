class_name AudioBuses
extends RefCounted
## The one place that makes the mixer's buses. Each is made once and sends to Master from its birth.
##
## Why nobody else may: the engine mixes on a thread of its own and reads the list of buses there. set_bus_send(), add_bus() and
## move_bus() write to that list WITHOUT the audio lock (Godot a661dfdbc, servers/audio/audio_server.cpp). The mixer that
## reads in the same moment finds an empty name or a list being moved, and the game dies with a null read in
## AudioServer::_mix_step. ensure_buses() used to name every bus's send again with each cue played: one death in 32
## duels of 22 December 2026. Setting bus_count and set_bus_name() do take the lock, and a bus made by bus_count sends to
## Master already. tools/audio_bus_lint fails when one of the unlocked calls stands anywhere in game/.


## Makes those of `names` that are missing, and says which it made. Cheap when all are there.
static func need(names: Array[StringName]) -> Array[StringName]:
	var made: Array[StringName] = []
	for bus: StringName in names:
		if AudioServer.get_bus_index(bus) != -1:
			continue
		var i: int = AudioServer.bus_count
		AudioServer.bus_count = i + 1
		AudioServer.set_bus_name(i, bus)
		made.append(bus)
	return made
