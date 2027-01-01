extends "res://tools/visual_audit/close_lens_film.gd"
## The lens under a roof in the rooms the game has: a cottage of the country, the healer's house of the walked town, the Flagon with its upper
## floor, the first rooms of a delve. He goes in, into the tightest corner, to the far end, up the stair, and looks round in each.
##   RP1  above the hips he is never cut (at most CUT of the ticks: a step of the stair may take him for a moment)
##   RP2  the picture changes between him and his own eyes at most CHANGES times in a place
##   RP4  the lens is never in a wall or past one
##   RP5  in the Flagon of an evening nobody stands half gone but while he goes or comes (at most GHOSTS of the ticks), and hardly ever two are gone at once
##   RP6  he is in the picture: his own eyes at most OWN of the ticks, and hardly ever (BLIND) is a wall all there is to see
##   RP7  the key "forward" takes him to the middle of the picture (ASKEW degrees; with a foe on him test_fight_axis asks it)
##   RP8  where he stands still in a tight corner of the Flagon he is seen, a second after he has turned, whichever way he looks
##   RP3  no more than BARE of the ticks show a wall nearer than 0.8 m before the lens
## Run: godot --headless --path game --fixed-fps 60 --script res://actors/player/tests/test_room_lens_places.gd   (exit = failed checks)

const CUT := 0.005
const CHANGES := 5
const BARE := 0.10
const GHOSTS := 0.12
const TWO := 0.05
const OWN := 0.05
const BLIND := 0.005
const ASKEW := 4.0


func _run() -> void:
	_args.merge({"pics": "0", "home": "cottage_nw", "delve": "1", "both": "1", "view": "tp", "hour": "20.5", "stands": "1"}, true)
	root.size = Vector2i(960, 540)
	await _prefab("cottage")
	_shot = 0
	await _valley()
	_tell()
	var bad := int(not _new_hall)
	print("  [%s] RP0 :: the Flagon is the hall a new player gets" % ("PASS" if _new_hall else "FAIL"))
	for name: String in ["cottage", "home", "home by hand", "flagon", "delve"]:
		var s: Dictionary = _sum.get(name, {})
		if s.is_empty() or s.n < 200:
			print("  [FAIL] RP0 :: %s was not walked" % name)
			bad += 1
			continue
		var n := maxf(s.n, 1)
		for row: Array in [["RP1", s.cut / n <= CUT, "cut above the hips in %d of %d ticks" % [s.cut, s.n]], ["RP2", s.changes <= CHANGES, "%d changes, his own eyes %.0f %%" % [s.changes, 100.0 * s.out / n]],
				["RP3", s.bare / n <= BARE, "a wall nearer than 0.8 m in %.0f %%" % (100.0 * s.bare / n)],
				["RP6", s.out / n <= OWN and s.blind / n <= BLIND, "his own eyes %.0f %%, and a wall all the picture in %d ticks" % [100.0 * s.out / n, s.blind]],
				["RP7", rad_to_deg(s.askew) <= ASKEW, "forward goes %.1f degrees beside the middle of the picture" % rad_to_deg(s.askew)],
				["RP4", s.wall == 0, "in or behind a wall in %d ticks %s" % [s.wall, s.wall_at]],
				["RP5", s.ghosts / n <= GHOSTS and s.gone / n <= TWO, "somebody half gone in %d ticks, more than one gone in %d (people by: %d)" % [s.ghosts, s.gone, s.people]]]:
			var at := PackedStringArray()                    # (where: on the red line itself, or it does not come back from the runners)
			if not row[1] and s.has("notes"):
				for note: String in s["notes"]:
					if at.size() < 9 and (" cut " if row[0] == "RP1" else " out ") in note:
						at.append(note)
			print("  [%s] %s :: %s: %s %s" % ["PASS" if row[1] else "FAIL", row[0], name, row[2], " | ".join(at)])
			bad += int(not row[1])
	for name: String in STANDS:
		var row: Array = _stood.get(name, [0, 0, PackedStringArray()])
		print("  [%s] RP8 :: the Flagon, %s: he is not to be seen on %d of %d looks: %s" % ["PASS" if row[0] > 0 and row[1] == 0 else "FAIL", name, row[1], row[0], " | ".join(row[2])])
		bad += int(row[0] == 0 or row[1] > 0)
	var was := 0
	var told := PackedStringArray()
	for name: String in _stood_before:
		was += _stood_before[name][1]
		told.append_array(_stood_before[name][2])
	print("  [%s] RP9 :: with room it cannot come to counted as room he is lost there: %s" % ["PASS" if was > 0 else "FAIL", " | ".join(told)])
	bad += int(was == 0)
	print("ROOM LENS PLACES: %d failed" % bad)
	quit(bad)
