class_name OrientationInteriorCard
extends Node
## The orientation card inside an interior (the Sunken Flagon's inn scene, entered by its door): the valley's line is
## read once from the realm-travel snapshot the launcher keeps (`active_journey.valley_snapshot`), and the current
## step goes on the interior's orientation card instead of the five arrival beats. Read-only: the line moves in the
## valley (the door's way back out counts Marta's welcome there); her welcome in here turns this card's own copy of it to
## the next step (`marta_spoke`), so it does not ask for what he has just had. One-line hook: `OrientationInteriorCard.tick(self)`
## in the interior's `_process`. Per local slot; no singletons.

const NODE_NAME := "OrientationInteriorCard"
const LineT := preload("res://quests/orientation/orientation_line.gd")

var host: Node = null
var beat: Dictionary = {}
var _done := false
var _copy: LineT = null


static func tick(interior: Node) -> void:
	var n := interior.get_node_or_null(NODE_NAME)
	if n == null:
		n = OrientationInteriorCard.new()
		n.name = NODE_NAME
		(n as OrientationInteriorCard).host = interior
		interior.add_child(n)
	(n as OrientationInteriorCard)._sync()


## P1 perf: a prewarmed or parked inn is walked into again via `InnEvening.reenter_interior`; reset the one-shot
## latch so the card reads the valley's latest orientation step on every entry.
static func reset(interior: Node) -> void:
	var n := interior.get_node_or_null(NODE_NAME)
	if n is OrientationInteriorCard:
		var c := n as OrientationInteriorCard
		c._done = false
		c.beat = {}
		c._copy = null
	var orch: Variant = interior.get(&"world_hud") if interior != null else null
	if orch != null and is_instance_valid(orch) and (orch as Object).get(&"onboarding_overlay") != null:
		var slot := int(interior.get(&"local_slot")) if interior.get(&"local_slot") != null else 0
		((orch as Object).get(&"onboarding_overlay") as Object).call(&"set_quest_beat", slot, {})


func _sync() -> void:
	if _done or host == null:
		return
	var orch: Variant = host.get(&"world_hud")
	if orch == null or not is_instance_valid(orch) or (orch as Object).get(&"onboarding_overlay") == null:
		return
	_done = true
	var launcher := FlagonDoor.launcher_of(host)
	if launcher == null:
		return
	var slot := int(host.get(&"local_slot")) if host.get(&"local_slot") != null else 0
	var d: Dictionary = {}
	# P1 perf parks the valley in memory at the door instead of writing a travel snapshot; read the live line first.
	var parked: Variant = launcher.get(&"_parked_valley")
	if parked is Node and is_instance_valid(parked):
		var ps: Variant = (parked as Node).get(&"session")
		if ps is Object:
			var pl := LineT.of(ps as Object)
			if pl != null and pl.has_slot(slot):
				d = pl.to_dict(slot)
	if d.is_empty():
		var aj: Variant = launcher.get(&"active_journey")
		var snap: Dictionary = (aj as Dictionary).get("valley_snapshot", {}) if aj is Dictionary and (aj as Dictionary).get("valley_snapshot") is Dictionary else {}
		d = LineT.read_slot_from_save(String(snap.get("path", "")), slot)
	if d.is_empty():
		return
	var l := LineT.new()
	if not bool(l.from_dict(slot, d).get("ok", false)) or not l.is_active(slot):
		return
	l.set_card_hidden(slot, false)
	beat = l.beat(slot, Callable(self, &"_resolve"))
	if beat.is_empty():
		return
	if String(beat.get("step_id", "")) == "offer":
		beat = l.beat(slot, Callable(self, &"_resolve")) if l.begin(slot) else beat
	_copy = l
	_show(slot, orch)


## Marta has answered him in here (InnEvening._with_room).
static func marta_spoke(interior: Node) -> void:
	var c := interior.get_node_or_null(NODE_NAME) as OrientationInteriorCard
	if c == null or c._copy == null or not (String(c.beat.get("step_id", "")) in ["arrival", "welcome"]):
		return
	var slot := int(interior.get(&"local_slot"))
	c._copy.record(slot, "at_flagon")
	c._copy.record(slot, "welcomed")
	c.beat = c._copy.beat(slot, Callable(c, &"_resolve"))
	if not c.beat.is_empty():
		c._show(slot, interior.get(&"world_hud"))


func _show(slot: int, orch: Object) -> void:
	# Inside, the card only informs: both buttons put it away (the choices are made outside, or in the journal).
	beat["next_label"] = "Hide"
	beat["next_action"] = "hide"
	beat["dismiss_label"] = "Hide"
	beat["dismiss_action"] = "hide"
	var ov: Object = orch.get(&"onboarding_overlay")
	ov.call(&"set_quest_beat", slot, beat)
	if ov.has_signal(&"quest_beat_action") and not ov.is_connected(&"quest_beat_action", _on_action):
		ov.connect(&"quest_beat_action", _on_action)


func _on_action(slot: int, _action: String) -> void:
	var orch: Variant = host.get(&"world_hud") if host != null else null
	if orch != null and is_instance_valid(orch):
		((orch as Object).get(&"onboarding_overlay") as Object).call(&"set_quest_beat", slot, {})


func _resolve(t: String) -> String:
	return t.replace("{interact}", "E").replace("{move}", InputPrompt.move_keys(int(host.get(&"local_slot")) if host != null and host.get(&"local_slot") != null else 0)).replace("{open_journal}", "J")
