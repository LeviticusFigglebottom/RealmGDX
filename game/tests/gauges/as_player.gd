extends RefCounted
## A gauge's journey begins as a player's does. The launcher the tests share (test_flagon_door.gd make_launcher) gives a journey
## the room behind the Flagon's door and the old answer at that door, which only journeys of the released builds still have
## (QA's AUDIT_13, its correction of 30 December 2026). before() ahead of the launcher, after() once it is made, and wrong()
## says what is still not a player's: a gauge that gets an answer from it stops, for its numbers would be another game's.

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")


static func before() -> void:
	FD.rooms = RoomsSwitch.OLD if OS.get_environment("GAUGE_PLANT_OLD_ROOMS") == "1" else RoomsSwitch.NEW_JOURNEYS


static func after() -> void:
	FlagonDoor.one_verb = true


static func wrong(v: LivingValley) -> String:
	if RoomsSwitch.now() != RoomsSwitch.NEW_JOURNEYS:
		return "the journey has rooms number %d, a player's has %d" % [RoomsSwitch.now(), RoomsSwitch.NEW_JOURNEYS]
	if not FlagonDoor.one_verb:
		return "the Flagon's door answers as in the older builds"
	if OS.get_environment("REALM_REGION") == "" and v.world.region == null:
		return "the open country is not there"
	return ""
