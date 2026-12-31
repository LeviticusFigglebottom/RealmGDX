class_name StoryFigure
extends Node3D
## Somebody a story has put into the world who is not in the town's book: a body of his own (CrowdRig), described on a worker and
## built when the hero is near, standing, seated or on the run. No blow meets him. Talks find him through TalkScenes.place_person.

const NEAR_M := 40.0
const LOOK := {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"}

var person: Dictionary = {}
var seated := false
var fear := &""
var speed := 0.0
var rig: CrowdRig = null
var _look: Variant = null
var _anim: RigAnimator = null
var _rigs: CrowdRigFactory = null


static func make(p_name: String, p_person: Dictionary) -> StoryFigure:
	var f := StoryFigure.new()
	f.name = p_name
	f.person = p_person
	return f


func _exit_tree() -> void:
	if _rigs != null:
		_rigs.close()
		_rigs = null


func face(at: Vector3) -> void:
	rotation.y = atan2(at.x - global_position.x, at.z - global_position.z)


## `eye`: where the hero is.
func tick(dt: float, eye: Vector3) -> void:
	var near := eye.distance_to(global_position) < NEAR_M
	if near and rig == null and DisplayServer.get_name() != "headless":
		_draw()
	visible = near
	if rig == null or not near:
		return
	_anim.fear = fear
	_anim.speed = speed
	_anim.sit = &"sit" if seated else &""
	var pose := _anim.evaluate(dt)
	rig.set_pose(NpcAssembler.apply_posture(pose, _look, true, 7.0, rig.bearing_of(_look)) if seated else pose)


func _draw() -> void:
	if _rigs == null:
		_rigs = CrowdRigFactory.new()
	_rigs.begin_frame()
	if not _rigs.is_requested(name):
		_rigs.request(name, person, LOOK.merged({"wealth": person.get("wealth", &"common")}, true))
	var got := _rigs.take(name, RigBake.material(), null)
	if got.is_empty():
		return
	rig = got["rig"]
	_look = got["look"]
	add_child(rig)
	_anim = RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle).fit(rig)
	_anim.on_floor = true
	_rigs.close()
	_rigs = null
