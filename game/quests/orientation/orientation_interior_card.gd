class_name OrientationInteriorCard
extends Node
## The orientation card inside an interior (the Sunken Flagon's inn scene, entered by its door): the valley's line is
## read once from the realm-travel snapshot the launcher keeps (`active_journey.valley_snapshot`), and the current
## step goes on the interior's orientation card instead of the five arrival beats. Read-only: the line moves in the
## valley (the door's way back out counts Marta's welcome there). One-line hook: `OrientationInteriorCard.tick(self)`
## in the interior's `_process`. Per local slot; no singletons.

const NODE_NAME := "OrientationInteriorCard"
const LineT := preload("res://quests/orientation/orientation_line.gd")

var host: Node = null
var beat: Dictionary = {}
var _done := false


static func tick(interior: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var n := interior.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd tick:19")
	if n == null:
		n = OrientationInteriorCard.new()
		n.name = NODE_NAME
		(n as OrientationInteriorCard).host = interior
		interior.add_child(n)
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd tick:24")
	(n as OrientationInteriorCard)._sync()


## P1 perf: a prewarmed or parked inn is walked into again via `InnEvening.reenter_interior`; reset the one-shot
## latch so the card reads the valley's latest orientation step on every entry.
static func reset(interior: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var n := interior.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd reset:31")
	if n is OrientationInteriorCard:
		var c := n as OrientationInteriorCard
		c._done = false
		c.beat = {}
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd reset:35")
	var orch: Variant = interior.get(&"world_hud") if interior != null else null
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd reset:36")
	if orch != null and is_instance_valid(orch) and (orch as Object).get(&"onboarding_overlay") != null:
		var slot := int(interior.get(&"local_slot")) if interior.get(&"local_slot") != null else 0
		((orch as Object).get(&"onboarding_overlay") as Object).call(&"set_quest_beat", slot, {})


func _sync() -> void:
	var zzt := Time.get_ticks_usec()
	if _done or host == null:
		return
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:44")
	var orch: Variant = host.get(&"world_hud")
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:45")
	if orch == null or not is_instance_valid(orch) or (orch as Object).get(&"onboarding_overlay") == null:
		return
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:47")
	_done = true
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:48")
	var launcher := FlagonDoor.launcher_of(host)
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:49")
	if launcher == null:
		return
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:51")
	var slot := int(host.get(&"local_slot")) if host.get(&"local_slot") != null else 0
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:52")
	var d: Dictionary = {}
	# P1 perf parks the valley in memory at the door instead of writing a travel snapshot; read the live line first.
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:54")
	var parked: Variant = launcher.get(&"_parked_valley")
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:55")
	if parked is Node and is_instance_valid(parked):
		var ps: Variant = (parked as Node).get(&"session")
		if ps is Object:
			var pl := LineT.of(ps as Object)
			if pl != null and pl.has_slot(slot):
				d = pl.to_dict(slot)
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:61")
	if d.is_empty():
		var aj: Variant = launcher.get(&"active_journey")
		var snap: Dictionary = (aj as Dictionary).get("valley_snapshot", {}) if aj is Dictionary and (aj as Dictionary).get("valley_snapshot") is Dictionary else {}
		d = LineT.read_slot_from_save(String(snap.get("path", "")), slot)
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:65")
	if d.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:67")
	var l := LineT.new()
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:68")
	if not bool(l.from_dict(slot, d).get("ok", false)) or not l.is_active(slot):
		return
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:70")
	l.set_card_hidden(slot, false)
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:71")
	beat = l.beat(slot, Callable(self, &"_resolve"))
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:72")
	if beat.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:74")
	if String(beat.get("step_id", "")) == "offer":
		beat = l.beat(slot, Callable(self, &"_resolve")) if l.begin(slot) else beat
	# Inside, the card only informs: both buttons put it away (the choices are made outside, or in the journal).
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:77")
	beat["next_label"] = "Hide"
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:78")
	beat["next_action"] = "hide"
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:79")
	beat["dismiss_label"] = "Hide"
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:80")
	beat["dismiss_action"] = "hide"
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:81")
	var ov: Object = (orch as Object).get(&"onboarding_overlay")
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:82")
	ov.call(&"set_quest_beat", slot, beat)
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _sync:83")
	if ov.has_signal(&"quest_beat_action") and not ov.is_connected(&"quest_beat_action", _on_action):
		ov.connect(&"quest_beat_action", _on_action)


func _on_action(slot: int, _action: String) -> void:
	var zzt := Time.get_ticks_usec()
	var orch: Variant = host.get(&"world_hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "orientation_interior_card.gd _on_action:89")
	if orch != null and is_instance_valid(orch):
		((orch as Object).get(&"onboarding_overlay") as Object).call(&"set_quest_beat", slot, {})


func _resolve(t: String) -> String:
	var zzt := Time.get_ticks_usec()
	return t.replace("{interact}", "E").replace("{move}", InputPrompt.move_keys(int(host.get(&"local_slot")) if host != null and host.get(&"local_slot") != null else 0)).replace("{open_journal}", "J")
