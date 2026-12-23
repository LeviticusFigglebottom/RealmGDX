extends SceneTree
## B2 cloud X, LH: the ValleyLife hook. From New Journey, a provider's station is offered by the walked valley's own
## interact key: it is a candidate, the HUD prompt names it, E uses it. Planted fault (LH4): a candidate that names
## a provider nobody registered is refused, not run.
##
## Run: godot --headless --path game --script res://tests/life/test_valley_life_hook.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0


class Probe extends RefCounted:
	var at := Vector3.ZERO
	var used := 0
	func interact_candidates(_lv: Node, _pos: Vector3, _fwd: Vector3) -> Array:
		return [{"id": "probe:post", "pos": at, "reach": 2.5, "fixed": true}]
	func interact_prompt(_lv: Node, _t: Dictionary) -> String:
		return "[@interact] Read the probe post"
	func use_interact_target(_lv: Node, _t: Dictionary) -> bool:
		used += 1
		return true


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "life_hook")
	var v: LivingValley = j.get("v")
	_gate("LH0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		_end(j)
		return
	var p := Probe.new()
	var here := v.player_actor.global_position
	p.at = here + Vector3(6.0, 0.0, 0.0)
	ValleyLife.of(v).add_provider("probe", p)
	await LJ.walk_to(self, v, p.at, 1.0)
	var t := v.interact_target()
	_gate("LH1", String(t.get("kind", "")) == ValleyLife.KIND and String(t.get("provider", "")) == "probe",
		"the provider's post is what the interact key would use", str(t.get("id", "")))
	_gate("LH2", LJ.prompt(v) == "[@interact] Read the probe post", "the HUD prompt names it", LJ.prompt(v))
	await LJ.press(self, v, &"interact")
	_gate("LH3", p.used == 1, "pressing interact uses it once", "used=%d" % p.used)
	var forged := {"kind": ValleyLife.KIND, "provider": "nobody", "id": "x"}
	_gate("LH4", not v.use_interact_target(forged) and p.used == 1, "planted fault: an unregistered provider is refused")
	_end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("LIFE HOOK: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
