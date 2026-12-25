extends SceneTree
## Cloud Z, QA's V189 (docs/cloud/qa/ROWS_3.md): the view he chose by the key is the one he comes back to.
##   VK1  a New Journey opens over the shoulder; the view key gives him his own eyes
##   VK2  a quick save and a quick load keep them
##   VK3  quit and start again (a new launcher on the same prefs): his own eyes, before any key
##   VK4  and the key gives the shoulder back, which is kept as well
##   VK5  planted: without the keeping (LivingValley._keep_view unbound) a load forgets it
##   godot --headless --path game --script res://tests/z/test_z_view_kept.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(300)])


func _initialize() -> void:
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


## The view key held for two physics frames, as the controller polls it.
func _view_key() -> void:
	Input.action_press(&"toggle_view")
	await _frames(2)
	Input.action_release(&"toggle_view")
	await _frames(3)


func _valley(j: Dictionary) -> LivingValley:
	return (j["launcher"] as RealmLauncher).active_world as LivingValley


func _go() -> void:
	var j := await LJ.begin(self, "z_view")
	var v := j.get("v") as LivingValley
	if not bool(j.get("ok", false)):
		_ok("VK0", false, "a journey begins", j.get("error", ""))
		quit(1)
		return
	await _frames(20)
	var first := v.player_ctrl.view
	await _view_key()
	_ok("VK1", first == &"tp" and v.player_ctrl.view == &"fp", "the key gives him his own eyes", [first, v.player_ctrl.view])
	v.action_quick_save(true)
	v.action_quick_load(true)
	await _frames(20)
	v = _valley(j)
	_ok("VK2", v.player_ctrl.view == &"fp", "a quick load keeps them", v.player_ctrl.view)
	await LJ.finish(self, j)

	var j2 := await LJ.begin(self, "z_view")       # the same player: his settings are where he left them
	v = j2.get("v") as LivingValley
	await _frames(20)
	_ok("VK3", v.player_ctrl.view == &"fp", "started again: his own eyes", v.player_ctrl.view)
	await _view_key()
	v.action_quick_save(true)
	v.action_quick_load(true)
	await _frames(20)
	v = _valley(j2)
	_ok("VK4", v.player_ctrl.view == &"tp", "and the shoulder is kept as well", v.player_ctrl.view)

	v.player_ctrl.view_chosen = Callable()
	await _view_key()
	var chosen := v.player_ctrl.view
	v.action_quick_save(true)
	v.action_quick_load(true)
	await _frames(20)
	v = _valley(j2)
	_ok("VK5", chosen == &"fp" and v.player_ctrl.view == &"tp", "planted: unkept, a load forgets it", [chosen, v.player_ctrl.view])
	print("VIEW KEPT: %d/%d passed" % [_checks - _failed, _checks])
	await LJ.finish(self, j2)
	quit(1 if _failed > 0 else 0)
