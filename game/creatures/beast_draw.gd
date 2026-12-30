class_name BeastDraw
extends Node3D
## Draws the fighting beasts of the valley (wolves, stags) from ValleyCombatEncounters' records: one CreatureCrowd per
## species. The record's state picks the clip; the feet go by the metres the body really moved; the wind-up and the
## lunge run on the attack's own clock, so the crouch deepens until the very moment the wolf springs.
##
## A circling wolf faces its quarry in the rules while it moves sideways. It is drawn walking the way it goes, with
## its head turned to the quarry, and comes square again as it crouches.

const TURN := 7.0                 # rad/s the drawn body comes round to the way it goes
const CASTS := {"wolf": true, "stag": true}

var ground := Callable()          # (x, z, fallback) -> y
var _crowds: Dictionary = {}      # species -> CreatureCrowd
var _seen: Dictionary = {}        # record id -> {play, at, yaw, pitch, coat}


func sync(species: String, beasts: Array, dt: float) -> void:
	var crowd: CreatureCrowd = _crowds.get(species)
	if crowd == null:
		crowd = CreatureCrowd.make("Beast_" + species, species, [], maxi(4, beasts.size()), bool(CASTS.get(species, false)))
		add_child(crowd)
		_crowds[species] = crowd
	crowd.begin()
	for b: Dictionary in beasts:
		var alive := bool(b["alive"])
		if not alive and float(b.get("corpse_t", -1.0)) <= 0.0:
			continue
		var pos: Vector3 = b["pos"]
		var yaw := float(b["yaw"])
		var id := String(b["id"])
		var m: Dictionary = _seen.get(id, {})
		if m.is_empty():
			m = {"play": CreatureCrowd.Play.new(), "at": pos, "yaw": yaw, "pitch": 0.0, "speed": 0.0, "coat": _seen.size() % maxi(1, crowd.model.coats.size())}
			_seen[id] = m
		var step := pos - (m["at"] as Vector3)
		step.y = 0.0
		m["at"] = pos
		var metres := step.length()
		if metres > 2.0:
			metres = 0.0                      # put somewhere else, not walked
		if dt > 0.0:
			m["speed"] = lerpf(float(m["speed"]), metres / dt, minf(1.0, dt * 12.0))
		var play: CreatureCrowd.Play = m["play"]
		play.blood = float(b.get("blood", 0.0))
		var act := clip_for(species, b, float(m["speed"]), wrapf(atan2(step.x, step.z) - yaw, -PI, PI) if metres > 0.001 else 0.0)
		var to := yaw
		if String(act[0]).begins_with("prowl") and metres > 0.001:
			to = yaw + clampf(wrapf(atan2(step.x, step.z) - yaw, -PI, PI), -1.35, 1.35)
		elif String(act[0]).begins_with("prowl"):
			to = float(m["yaw"])
		var rate := TURN * (2.5 if String(act[0]) in ["crouch", "lunge", "leap"] else 1.0)
		m["yaw"] = lerp_angle(float(m["yaw"]), to, minf(1.0, rate * dt)) if dt > 0.0 else to
		crowd.advance(play, String(act[0]), dt, metres, float(act[2]))
		if float(act[1]) >= 0.0:
			play.phase = clampf(float(act[1]), 0.0, 1.0)
		if ground.is_valid():
			var f := Vector3(sin(float(m["yaw"])), 0.0, cos(float(m["yaw"]))) * 0.45
			var rise := float(ground.call(pos.x + f.x, pos.z + f.z, pos.y)) - float(ground.call(pos.x - f.x, pos.z - f.z, pos.y))
			m["pitch"] = lerpf(float(m["pitch"]), clampf(-atan2(rise, 0.9), -0.45, 0.45), minf(1.0, dt * 8.0))
		var k := float(b.get("scale", 1.0))
		crowd.add(Transform3D((Basis(Vector3.UP, float(m["yaw"])) * Basis(Vector3.RIGHT, float(m["pitch"]))).scaled(Vector3.ONE * k), pos + Vector3.UP * float(b.get("lift", 0.0))), play, int(m["coat"]))
	crowd.finish()


static func _leaps(species: String) -> bool:
	return (CreatureLibrary.spec_of(species).get("clips", {}) as Dictionary).has("leap")


## [clip, phase set by the fight's clock or -1, crossfade seconds] for one record.
static func clip_for(species: String, b: Dictionary, speed: float, side := 0.0) -> Array:
	if not bool(b["alive"]):
		return ["dead", -1.0, 0.12]
	if species == "stag":
		if speed > 4.0:
			return ["run", -1.0, 0.18]
		if speed > 2.0:
			return ["trot", -1.0, 0.2]
		if speed > 0.15:
			return ["walk", -1.0, 0.3]
		if bool(b.get("fleeing", false)):
			return ["alert", -1.0, 0.1]
		return ["graze" if String(b.get("frame", "")) == "graze" else "stand", -1.0, 0.5]
	match String(b["state"]):
		"staggered":
			return ["hurt", -1.0, 0.08]
		"windup":
			return ["crouch", float(b.get("windup_clock", 0.0)) / maxf(0.05, float(b.get("windup_sec", 0.5))), 0.12]
		"active":
			return ["leap" if bool(b.get("leap", false)) and _leaps(species) else "lunge", float(b.get("state_t", 0.0)) / maxf(0.05, float(b.get("active_sec", 0.36))), 0.05]
		"recover":
			return ["recover", -1.0, 0.12]
		"howl":
			return ["howl" if String(b.get("frame", "")) == "howl" else "alert", -1.0, 0.2]
	if speed > 3.2:
		return ["run", -1.0, 0.15]
	if bool(b.get("aggro", false)) and String(b["state"]) == "circle":
		if absf(side) < 0.35:
			return ["prowl", -1.0, 0.25]
		return ["prowl_r" if side > 0.0 else "prowl_l", -1.0, 0.25]
	if speed > 1.2:
		return ["trot", -1.0, 0.25]
	if speed > 0.1:
		return ["walk", -1.0, 0.25]
	return ["alert" if bool(b.get("aggro", false)) else "stand", -1.0, 0.35]


func drawn() -> int:
	var n := 0
	for c: CreatureCrowd in _crowds.values():
		n += 1 if c.visible else 0
	return n
