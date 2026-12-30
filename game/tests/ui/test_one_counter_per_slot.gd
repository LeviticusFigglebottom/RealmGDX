extends SceneTree
## Playtest 3, A9: a player's slot has one counter for its commands, the slot's own row. Who counts for himself is refused for good as
## soon as somebody else sends for the same slot.
##   OC1  the hero's source is heard after a page has sent (and `planted`: a source that counts for itself is not)
##   OC2  the valley's spell caster is heard after its player was joined anew (a new body, a load)
##   OC3  every script that puts a player's command on a bus takes the number from the row, or is on the list with its reason
##   OC4  the war band keeps no count of its own: a command carries the number its slot's row gave it
##   godot --headless --path game --script res://tests/ui/test_one_counter_per_slot.gd

## Senders whose number comes from the caller or from the wire.
const KNOWN := {
	"res://core/commands/command_bus.gd": "the bus",
	"res://net/coop_sim_state.gd": "numbers come over the wire; each peer is the only sender of its slot, and takes the host's count with every snapshot",
	"res://themes/planner_core.gd": "a bus of its own; the caller gives the number",
	"res://themes/steampunk/steampunk_mechanics.gd": "a bus of its own; the caller gives the number",
	"res://world/land_plan/mobile_settlement.gd": "a bus of its own; the caller gives the number",
	"res://scenes/inn/inn_bubble.gd": "hands an accepted command on to the store",
}
var fails := 0


class HeardBand extends WarBand:
	var heard: Array[int] = []

	func execute(cmd: GameCommand) -> Dictionary:
		heard.append(cmd.client_seq)
		return super(cmd)


func ok(id: String, good: bool, what: String) -> void:
	print("[%s] %s %s" % ["PASS" if good else "FAIL", id, what])
	if not good:
		fails += 1


func _init() -> void:
	var bus := CommandBus.new()
	var s := bus.slots.join(77)
	bus.register_actor(77, func(_c: GameCommand) -> void: pass)
	var hero := CommandSource.new(bus, 77, s)
	var first := hero.send(&"jump")
	var page := bus.submit(GameCommand.make(77, &"equip", {"family": &"blade"}, s, int(bus.slots.row(s)["last_client_seq"]) + 1))
	var after := hero.send(&"move", {"dir": Vector3.FORWARD})
	ok("OC1", first == "" and page == "" and after == "", "he walks after the pack has sent: %s" % after)
	var own := 1                                                    # planted: he counts for himself, as before
	own += 1
	ok("OC1", bus.submit(GameCommand.make(77, &"move", {"dir": Vector3.BACK}, s, own)) != "", "control: a source with a counter of its own is refused")

	var c := ValleySpellCaster.new()
	c.bus = CommandBus.new(c.slots)
	c.players.clear()
	c.slots.join(88, 0, 0)
	c.bus.register_actor(88, func(_c: GameCommand) -> void: pass)
	var why := ""
	for k in 3:
		why += c.bus.submit(GameCommand.make(88, &"jump", {}, 0, c._next_seq(0)))
	c.slots.join(88, 0, 0)
	why += c.bus.submit(GameCommand.make(88, &"jump", {}, 0, c._next_seq(0)))
	ok("OC2", why == "", "the caster is heard after the slot was joined anew: %s" % why)
	c.free()

	var band := HeardBand.new(1)
	band.submit(0, &"warband_muster", {}, 0, 41)
	band.submit(0, &"warband_muster", {}, 0, 45)
	band.submit(0, &"warband_muster")
	ok("OC4", band.heard == ([41, 45, 0] as Array[int]) and not band.ensure_slot(0).has("seq"), "the band's numbers are the row's: %s" % [band.heard])

	var loose: Array[String] = []
	var n := _scan("res://", loose)
	ok("OC3", n >= 15 and loose.is_empty(), "%d scripts send on a bus; with a number of their own: %s" % [n, loose])
	quit(1 if fails > 0 else 0)


func _scan(dir: String, loose: Array[String]) -> int:
	var n := 0
	for d: String in DirAccess.get_directories_at(dir):
		if not d in ["tests", "tools", ".godot", "addons", "spikes"]:
			n += _scan(dir.path_join(d), loose)
	for f: String in DirAccess.get_files_at(dir):
		if not f.ends_with(".gd"):
			continue
		var p := dir.path_join(f)
		var t := FileAccess.get_file_as_string(p)
		if not (t.contains("bus.submit(") and t.contains("GameCommand")):
			continue
		n += 1
		if not KNOWN.has(p) and not t.contains("last_client_seq"):
			loose.append(p)
	return n
