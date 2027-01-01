class_name DbNameHold
extends Node
## The key held to speak the king's name (DbBarrow): begun while he stands open, HOLD_S long, a ring filling round the key on the HUD. Let go,
## struck, or out of his hearing: nothing has happened. A tap does nothing at all. What he says ends the fight and leaves the hoard, so it is
## never the matter of one slip of the finger.

const HOLD_S := 0.6
const HEAR_M := 2.8

var barrow: DbBarrow = null
var held_s := 0.0
var held := false
var _lv: Node = null
var _slot := 0
var _pid := ""
var _hp := 0.0
var _ring: Control = null


## The key went down on point `pid` (DbBossLive.points).
func begin(lv: Node, pid: String, slot: int) -> void:
	_lv = lv
	_pid = pid
	_slot = slot
	_hp = _health()
	held_s = 0.0
	held = true
	_draw_ring()


func _process(dt: float) -> void:
	if not held:
		return
	var bl := barrow.boss_live()
	if bl == null or bl.finished or not is_instance_valid(_lv) or not Input.is_action_pressed(&"interact") or _health() < _hp - 0.01 or not _hears(bl):
		_let_go()
		return
	held_s += dt
	if _ring != null and is_instance_valid(_ring):
		_ring.queue_redraw()
	if held_s >= HOLD_S:
		_let_go()
		barrow.tell(_lv, bl.use(_pid, _slot))


func _exit_tree() -> void:
	_let_go()


func _let_go() -> void:
	held = false
	held_s = 0.0
	if _ring != null and is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null


func _him() -> Object:
	var a: Variant = _lv.get(&"player_actor") if is_instance_valid(_lv) else null
	return a as Object if a is Object and is_instance_valid(a) else null


func _health() -> float:
	var a := _him()
	return float(a.get(&"hp")) if a != null else 0.0


func _hears(bl: DbBossLive) -> bool:
	var a := _him()
	var rec := bl.boss_rec()
	return a is Node3D and not rec.is_empty() and bool(rec.alive) and bl.best.cell_to_world(rec.cell).distance_to((a as Node3D).global_position) <= HEAR_M + 0.6


## Round the key the HUD shows beside the words.
func _draw_ring() -> void:
	var hud: Variant = _lv.get(&"hud") if _lv != null else null
	var cap: Variant = (hud as Object).get(&"_prompt_key") if hud is Object and is_instance_valid(hud) else null
	if not cap is Control:
		return
	_ring = Control.new()
	_ring.name = "NameRing"
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(cap as Control).add_child(_ring)
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ring := _ring                          # (it is drawn once more after it has been let go)
	ring.draw.connect(func() -> void:
		var c := ring.size * 0.5
		var r := maxf(ring.size.x, ring.size.y) * 0.5 + 6.0
		ring.draw_arc(c, r, 0.0, TAU, 40, Color(0.0, 0.0, 0.0, 0.7), 6.0, true)
		ring.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(held_s / HOLD_S, 0.0, 1.0), 40, Color(String((DbBarrow.text().get("lord", {}) as Dictionary).get("ring", "white"))), 3.5, true))
