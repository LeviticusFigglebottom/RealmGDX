extends PlaceMoment
## The elder tree: plant it. Among the roots lies something that somebody brought once: an acorn, a horseshoe, a wooden bird. It wants to be
## in the ground, out of the old tree's shade. What is put there is up by morning, wants tying once, and by the third day it is a tree, and
## of what sort depends on what he buried.
## Kept: `planted` (the day, and one), `px`, `pz` (where, in tenths of a metre of the body's own), `tied`, `dark` (how often in the shade).

const HAND := "in_hand"

var carries := false
var _shown := -1
var _told_dark := false


func ready() -> void:
	carries = false
	_shown = -1
	gone(HAND)
	_lay()


func how() -> String:
	return String(end_row().get("id", ""))


func gift() -> Vector3:                   # among the roots, on the way he comes
	return at(1.3, 4.9)


## Out there it is the land's own height: looked for from above it was the new tree's own trunk, 2.4 m up, and the key did not reach it.
func place() -> Vector3:
	var x := float(num("px")) * 0.1
	var z := float(num("pz")) * 0.1
	if absf(x) < half.x and absf(z) < half.y:
		return at(x, z)
	var p := over(x, 0.0, z)
	return Vector3(p.x, PlaceMoments.ground(lv, p), p.z)


## The old tree's shade: under its crown nothing comes up.
func in_shade(p: Vector3) -> bool:
	return local(p).length() < rule("shade_m")


## How far it has come: 0 in the ground, 1 a sapling that wants tying, 2 tied, 3 a tree.
func grown() -> int:
	if num("planted") == 0:
		return -1
	var nights := day() - (num("planted") - 1)
	if nights <= 0:
		return 0
	if num("tied") == 0:
		return 1
	return 3 if day() > num("tied") - 1 else 2


## Buried in the shade it has come to nothing by the next day, and lies among the roots again.
func _withered() -> bool:
	return num("planted") != 0 and in_shade(place()) and day() > num("planted") - 1


func _lay() -> void:
	gone("gift")
	if num("planted") == 0 and ended() == 0 and not carries:
		thing("gift", gift(), yaw + 0.5, Vector2(0.4, 0.4), 0.5, func(c: PoiCanvas) -> void:
			_what(c, tale))
	var g := 3 if ended() != 0 else grown()
	_shown = g
	if g < 0:
		gone("young")
		return
	var big := g == 3 or ended() != 0
	thing("young", place(), yaw, Vector2(2.4, 2.4) if big else Vector2(0.8, 0.8), 6.2 if big else 2.4, func(c: PoiCanvas) -> void:
		_young(c, tale, g, how()), big, g * 10 + num(END))


static func _what(c: PoiCanvas, which: int) -> void:
	match which:
		0:
			lump(c, "bark", Vector3(0.0, 0.12, 0.0), Vector3(0.16, 0.16, 0.16), 0.05)
			box(c, "timber", Vector3(-0.12, 0.25, -0.12), Vector3(0.12, 0.3, 0.12))
		1:
			for q in 7:
				var a := PI * (0.1 + 0.8 * float(q) / 6.0)
				box(c, "rust", Vector3(cos(a) * 0.22, 0.0, sin(a) * 0.26), Vector3(cos(a) * 0.22 + 0.08, 0.1, sin(a) * 0.26 + 0.08))
		2:
			lump(c, "plank", Vector3(0.0, 0.14, 0.0), Vector3(0.12, 0.13, 0.24), 0.05)
			box(c, "plank", Vector3(-0.24, 0.18, -0.06), Vector3(0.18, 0.22, 0.06))


static func _young(c: PoiCanvas, which: int, g: int, end_id: String) -> void:
	lump(c, "soil", Vector3(0.0, 0.02, 0.0), Vector3(0.5, 0.18, 0.5), 0.15)
	if g == 0:
		return
	if g < 3:
		bar(c, "bark", Vector3.ZERO, Vector3(0.0 if g == 2 else 0.5, 1.3, 0.1), 1)
		for q in 5:
			box(c, "leaf", Vector3(-0.2 + 0.1 * float(q), 1.1 + 0.12 * float(q % 3), -0.1), Vector3(-0.05 + 0.1 * float(q), 1.3 + 0.12 * float(q % 3), 0.15))
		if g == 2:
			box(c, "timber", Vector3(0.2, 0.0, 0.0), Vector3(0.28, 1.5, 0.08))
			box(c, "cloth", Vector3(-0.05, 0.9, 0.0), Vector3(0.28, 1.0, 0.14))
		return
	bar(c, "bark", Vector3.ZERO, Vector3(0.2, 3.0, 0.0), 3)
	for q in 5:
		var a := float(q) * TAU / 5.0
		bar(c, "bark", Vector3(0.2, 2.6, 0.0), Vector3(cos(a) * 1.3, 3.8 + 0.3 * float(q % 2), sin(a) * 1.3), 1)
	var leaf: String = ["leaf", "rust", "leaf"][which]
	for q in 7:
		var b := float(q) * TAU / 6.0
		var r := 1.1 if q < 6 else 0.0
		lump(c, leaf, Vector3(cos(b) * r, 4.0 + 0.35 * float(q % 2) + (0.7 if q == 6 else 0.0), sin(b) * r), Vector3(0.8, 0.55, 0.8), 0.3)
	if which == 2 and end_id != "open":
		for q in 6:
			var d := float(q) * TAU / 6.0 + 0.4
			box(c, "plank", Vector3(cos(d) * 1.5, 3.4, sin(d) * 1.5), Vector3(cos(d) * 1.5 + 0.15, 3.55, sin(d) * 1.5 + 0.3))
	if end_id != "":
		box(c, "accent", Vector3(-0.2, 1.4, -0.2), Vector3(0.45, 1.55, 0.25))


func spots() -> Array:
	if ended() != 0:
		return []
	if carries:
		return [{"key": "plant", "at": me(), "reach": 3.0, "text": word("plant")}]
	match grown():
		-1:
			return [{"key": "take", "at": gift(), "text": word("take")}]
		1:
			return [{"key": "tie", "at": place(), "reach": 1.9, "text": word("tie")}] if not _withered() else []
		3:
			return [{"key": "tree", "at": place(), "reach": 2.4, "text": word("tree")}]
	return []


func use(key: String) -> void:
	match key:
		"take":
			carries = true
			_told_dark = false
			gone("gift")
			cue("taken" if tale != 1 else "taken_2", gift(), -4.0)
			say("taken")
		"plant":
			var l := local(me())
			carries = false
			gone(HAND)
			put("px", roundi(l.x * 10.0))
			put("pz", roundi((l.y) * 10.0))
			put("planted", day() + 1)
			put("tied", 0)
			sound("pe_tool_spade_1", me(), 0.0)
			say("in_shade" if in_shade(me()) else "in_light")
			_lay()
		"tie":
			put("tied", day() + 1)
			sound("pl_rope_1", place(), -4.0)
			say("tied")
			_lay()
		"tree":
			ask(word("tree_title"), word("tree_text"), [{"id": "keep", "text": word("keep")}, {"id": "open", "text": word("open")}])


func chose(id_c: String) -> void:
	if id_c in ["keep", "open"]:
		end(id_c)


func near(_dt: float, p: Vector3) -> void:
	if ended() != 0:
		return
	if carries:
		var f := looks()
		thing(HAND, p + Vector3(f.x, 0.0, f.y) * 0.4 + Vector3(0.0, 0.95, 0.0), atan2(f.x, f.y), Vector2(0.4, 0.4), 0.5, func(c: PoiCanvas) -> void:
			_what(c, tale))
		if not _told_dark and not in_shade(p):
			_told_dark = true
			say("light_here")
	elif _withered():
		put("planted", 0)
		put("dark", mini(num("dark") + 1, 99))
		say("withered")
		_lay()
	elif grown() != _shown:                  # a night has gone while he was here
		_lay()
