extends SceneTree
## Cloud CT: beaten out in the country, the hero wakes ON the ground there. The height of the place he is laid down at was
## asked of Belorgard's own terrain, which knows nothing past its edge: under Torunven (34 m up) he was put 19 m below the
## ground, fell through the world, and the net threw him to the valley's origin.
##   RW0  New Journey boots with the country on (seed 7)
##   RW1  Belorgard's terrain and the country disagree by metres at the spot (else the test proves nothing)
##   RW2  beaten beside a foe there, he wakes away from it, on the country's ground
##   RW3  five seconds on he still stands there: no fall caught, not thrown home
##   RW2p planted: laid down at the height Belorgard's terrain gives, RW2's check fails
##   godot --headless --path game --script res://tests/life/test_region_defeat_wake.gd
## Scaffolding: the foe is a row in a stand-in for the encounters (one bandit at the hero's feet); the wake is the game's.

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const SPOT := Vector3(600, 0, 90)

class OneFoe extends ValleyCombatEncounters:
	var at := Vector3.ZERO
	func get_lock_on_candidates(_slot: int = 0, _lockable_only := true) -> Array:
		return [{"pos": at, "valid": true}]
	func stand_down() -> int:
		return 0

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _on_ground(v: LivingValley, p: Vector3) -> bool:
	return absf(p.y - v.world.region.ground_y(p.x, p.z)) < 1.0


func _run() -> void:
	var D: RefCounted = TD.new(self, "region_defeat_wake")
	var j: Dictionary = await D.boot("", 7, TD.COUNTRY)
	var v: LivingValley = D.v
	_gate("RW0", bool(j.get("ok", false)) and v != null and v.world.region != null, "New Journey boots with the country on")
	if v == null or v.world.region == null:
		quit(1)
		return
	LJ.stand(v, SPOT)
	await D.wait_ground()
	await D.frames(30)
	var fell_at := v.player_actor.global_position
	var bel := float(v.world.landscape.ground_y_at(fell_at.x, fell_at.z))
	_gate("RW1", _on_ground(v, fell_at) and absf(bel - fell_at.y) > 5.0, "the country's ground is not Belorgard's here", "%.1f and %.1f" % [fell_at.y, bel])
	var real := v.combat_encounters
	var foe := OneFoe.new()
	foe.at = fell_at
	v.combat_encounters = foe
	v.last_defeat = {"outcome": "captured"}
	var caught := v.world.fall_net.respawns
	v._wake_clear_of_foes()
	v.combat_encounters = real
	foe.free()
	var to := v.player_actor.global_position
	var away := Vector2(to.x - fell_at.x, to.z - fell_at.z).length()
	_gate("RW2", String(v.last_defeat.get("woke", "")) == "away" and away >= 45.0 and _on_ground(v, to), "he wakes away from the foe, on the ground there", "%.0f m away, %.2f m off the ground" % [away, to.y - v.world.region.ground_y(to.x, to.z)])
	_gate("RW2p", not _on_ground(v, Vector3(to.x, float(v.world.landscape.ground_y_at(to.x, to.z)) + 0.1, to.z)), "planted: the height Belorgard's terrain gives is refused")
	await D.wait_ground()
	await D.frames(300)
	var now := v.player_actor.global_position
	_gate("RW3", v.world.fall_net.respawns == caught and _on_ground(v, now) and now.distance_to(to) < 5.0, "five seconds on he stands there still", "%s, %d falls" % [now, v.world.fall_net.respawns - caught])
	print("REGION DEFEAT WAKE: %d/%d passed" % [checks - fails, checks])
	await D.finish()
	quit(1 if fails > 0 else 0)
