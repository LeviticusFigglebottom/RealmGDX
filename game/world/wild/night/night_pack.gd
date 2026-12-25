extends WildBestiary
## A few of what walks after dark, on somebody's scent (HungryNight). A lair's bodies, minds and blows (WildBestiary); what is
## its own is that they come to him instead of waiting at home, stand off from a light, and go when it is over.

const HELD_MPS := 1.1
const AWAY_MPS := 2.6

var seek := Vector3.INF          # where they are going: he, or where he was
var come_mps := 1.6              # ... at this pace, until they are near enough to hunt him
var stand_off_m := 7.5           # ... and no nearer than this while `held`
var held := false                # he carries a light: they circle it. One he strikes in it fights back
var leaving := false             # it is over: they go, away from `seek`


func wake_radius(rec: Dictionary, row: Dictionary) -> float:
	return 0.0 if held or leaving else super.wake_radius(rec, row)


func _ai_step(rows: Array, out: Dictionary) -> void:
	if held or leaving:
		for rec: Dictionary in occupants:
			if bool(rec.alive) and (leaving or int(rec.hurt_by_slot) < 0) and float(rec.hold_t) <= 0.0:
				rec.awake = false
				rec.hurt_by_slot = -1
				(rec.ai as MonsterAI).state = &"idle"
	super._ai_step(rows, out)


func _live(rec: Dictionary) -> void:
	if not seek.is_finite():
		super._live(rec)
		return
	var me := cell_to_world(rec.cell as Vector3)
	var to := Vector3(seek.x - me.x, 0.0, seek.z - me.z)
	var d := to.length()
	var dir := to / d if d > 0.01 else Vector3.FORWARD
	var way := dir
	var mps := come_mps
	if leaving:
		way = -dir
		mps = maxf(AWAY_MPS, come_mps)
	elif held:
		var want := stand_off_m + float(posmod(int(rec.uid), 3)) * 0.9
		if d < want - 0.6:
			way = -dir
			mps = AWAY_MPS
		elif d < want + 1.2:
			way = dir.cross(Vector3.UP) * (1.0 if posmod(int(rec.uid), 2) == 0 else -1.0)
			mps = HELD_MPS
	rec.doing = "walk"
	var before := Vector3(rec.cell)
	rec.cell = _move_clamped(rec, before, before + way * mps / AI_HZ / S)
	var face := dir if held else way
	rec.yaw = lerp_angle(float(rec.yaw), atan2(face.x, face.z), 0.35)


## What a save keeps of them: one row a body, in order: {dead} or {hp_m, at (mm)}.
func rows() -> Array:
	return occupants.map(func(rec: Dictionary) -> Dictionary:
		if not bool(rec.alive):
			return {"dead": true}
		var p := cell_to_world(rec.cell as Vector3)
		return {"hp_m": roundi((rec.ai as MonsterAI).hp * 1000.0), "at": [roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0)]})


## A load: the dead stay dead (and searched), the hurt stay hurt.
func restore_rows(rr: Array) -> void:
	for i in mini(rr.size(), occupants.size()):
		var rec: Dictionary = occupants[i]
		var r: Dictionary = rr[i]
		if bool(r.get("dead", false)):
			rec.alive = false
			rec.corpse_t = 1.0e6
			rec.loot_rolled = true
		else:
			var ai: MonsterAI = rec.ai
			ai.hp = clampf(float(r.get("hp_m", ai.hp * 1000.0)) / 1000.0, 1.0, ai.max_hp)
