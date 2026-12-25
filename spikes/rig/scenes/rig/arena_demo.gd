extends RigArena
## The test yard as a playable scene: the player plus a guarded and an open dummy.

var player: PlayerController


func _ready() -> void:
	super()
	player = RigWorld.spawn_player(self, ground(60, 120, 0.5), PI, mat, glow)
	player.cam.make_current()
	var a := RigWorld.spawn_dummy(self, ground(52, 96, 0.5), 0.0, mat, glow, RigWorld.LOOKS[1], 1, &"blade")
	a.block_mode = &"react"
	a.retaliate = true
	var b := RigWorld.spawn_dummy(self, ground(72, 96, 0.5), 0.0, mat, glow, RigWorld.LOOKS[2], 2, &"heavy", &"brute")
	b.patrol = [ground(72, 96, 0.5), ground(100, 96, 0.5)]
