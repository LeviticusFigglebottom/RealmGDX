class_name NatureVoice
extends Node3D
## The sound of the open country round each player: songbirds from the trees by day (thick at dawn), crows over stark
## ground, bees where flowers and hives are, moths and far wolves by night, brooks through WaterVoice. Nothing sings in
## a storm. Sounds come from places: a bird from a tree's height 8 to 26 m off, the next from somewhere else.
##
## Seeded draws (hashes of a running count), one voice a player at a time; calls go through the SoundBank's
## own pool, buses and preferences. ValleyWorld makes it with the visuals.

const SONG := [&"bird_song_1", &"bird_song_2", &"bird_song_3"]
const CROW := [&"crow_caw_1", &"crow_caw_2", &"crow_caw_3"]
const STARK := ["ashlands", "blighted_land", "warscar", "necropolis_plain", "obsidian_fields", "witchwood", "highland_moor", "salt_marsh"]
const BARREN := ["desert_dunes", "badlands", "redrock_canyon", "glacier", "crystal_barrens"]

var region: RegionPager = null
var seed_val := 1
var basin := "temperate_meadow"
var focus_fn := Callable()
var night_fn := Callable()              # () -> 0 by day, 1 in full night
var carpet: GroundCarpet = null          # its `calm`: 0 in a storm
var bank_fn := Callable()                # () -> SoundBank
var places_sing := false                 # the places' layer (game/audio/world) sings of the biome: here only what stands here, the bees at a hive
var played: Array = []                   # the last calls [cue, place] (tests)
var _wait: Array = []
var _n := 0


func _u(k: int) -> float:
	return NatureDesign.h2(_n, k, seed_val + 8801)


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var focus: Array[Vector3] = focus_fn.call() if focus_fn.is_valid() else ([] as Array[Vector3])
	zzt = LoadTrace.zz(zzt, "nature_voice.gd _process:34")
	while _wait.size() < focus.size():
		_wait.append(2.0 + 3.0 * NatureDesign.h2(_wait.size(), 3, seed_val))
	zzt = LoadTrace.zz(zzt, "nature_voice.gd _process:36")
	for i in focus.size():
		_wait[i] = float(_wait[i]) - dt
		if float(_wait[i]) > 0.0:
			continue
		_n += 1
		_wait[i] = _sing(focus[i], i)


## One call for the player at `at`; answers the seconds to the next.
func _sing(at: Vector3, slot: int) -> float:
	var night := float(night_fn.call()) if night_fn.is_valid() else 0.0
	var biome := basin
	var woods := 0.35
	if region != null and maxf(absf(at.x), absf(at.z)) > 256.0:
		biome = region.design.biome_at(at.x, at.z)
		woods = region.design.woods(at.x, at.z)
	if BARREN.has(biome) or (carpet != null and is_instance_valid(carpet) and carpet.calm < 0.25):
		return 14.0
	if places_sing:
		return _bees(at, slot) if night < 0.4 and _u(4) < 0.35 else 6.0
	var a := _u(1) * TAU
	var d := lerpf(8.0, 26.0, _u(2))
	var p := at + Vector3(cos(a) * d, 3.0 + 5.0 * _u(3), sin(a) * d)
	var stark := STARK.has(biome)
	if night > 0.55:
		if _u(4) < 0.10 and woods > 0.3:
			_play(&"wolf_howl_1" if _u(5) < 0.5 else &"wolf_howl_2", at + Vector3(cos(a), 0.0, sin(a)) * 95.0, slot, -12.0, 0.9, 160.0)
			return 40.0 + 60.0 * _u(6)
		if _u(4) < 0.45:
			_play(&"moth_flutter", at + Vector3(cos(a) * 2.5, 0.8, sin(a) * 2.5), slot, -16.0, 1.0, 9.0)
		return 9.0 + 14.0 * _u(6)
	if stark:
		_play(CROW[int(_u(5) * 2.99)], p + Vector3(cos(a), 0.4, sin(a)) * 18.0, slot, -8.0, 0.92 + 0.1 * _u(7), 80.0)
		return 11.0 + 16.0 * _u(6)
	if _u(4) < 0.35:
		var hummed := _bees(at, slot)
		if hummed < 6.0:
			return hummed
	_play(SONG[int(_u(5) * 2.99)], p, slot, lerpf(-13.0, -6.0, _u(8)), 0.88 + 0.26 * _u(7), 42.0)
	return lerpf(7.5, 2.2, clampf(woods * 1.2, 0.0, 1.0)) * (0.5 + 1.1 * _u(6))


## Bees where hives and orchards stand within 14 m; answers the seconds to the next call, 6 when there are none.
func _bees(at: Vector3, slot: int) -> float:
	if region != null and region.places != null:
		for it: Dictionary in region.places.items_in(Rect2(at.x - 14.0, at.z - 14.0, 28.0, 28.0)):
			if it["kind"] == "hives" or it["kind"] == "orchard" or it["kind"] == "blossom_ring":
				var q: Vector2 = it["pos"]
				_play(&"flies_buzz", Vector3(q.x, at.y, q.y), slot, -14.0, 0.8, 16.0)
				return 4.0
	return 6.0


func _play(cue: StringName, p: Vector3, slot: int, db: float, pitch: float, reach: float) -> void:
	played.append([cue, p])
	if played.size() > 16:
		played.pop_front()
	var bank: SoundBank = bank_fn.call() if bank_fn.is_valid() else null
	if bank != null and is_instance_valid(bank):
		bank.play_3d(cue, p, SoundBank.BUS_AMBIENCE, seed_val + _n, slot, pitch, db, reach)
