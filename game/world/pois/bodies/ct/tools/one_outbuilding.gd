extends RefCounted
## Draws one small building in the middle of an empty plot (a body's script for the look and the test, no kind of place).
## spec: {"out": its name, "turned": bool, "work": what a lean-to is for}

const Out := preload("res://world/pois/bodies/ct/ct_outbuildings.gd")
const ALL: Array[String] = ["shed", "privy", "coop", "oven", "rick", "woodpile", "dog_box", "annex"]
const KIND := "_one_outbuilding"


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var t := bool(spec.get("turned", false))
	var old := bool(spec.get("old", false))
	match String(spec["out"]):
		"shed": Out.shed(c, 0, 0, t, 1, String(spec.get("work", "")), old)
		"privy": Out.privy(c, 0, 0, t, 1, old)
		"coop": Out.coop(c, 0, 0, t, 1, old)
		"oven": Out.oven(c, 0, 0, t, 1, old)
		"rick": Out.rick(c, 0, 0, t, 1, 12, old)
		"woodpile": Out.woodpile(c, 0, 0, t, 8, old)
		"dog_box": Out.dog_box(c, 0, 0)
		"annex": Out.annex(c, -7, -12, 7, 10, 12, 1, String(spec.get("work", "plank")))
		"planted": spec["by"].call(c)


## Main thread, before any body is made: this script stands among the kinds.
static func enlist() -> void:
	PoiBody.warm()
	PoiBody._rows[KIND] = {"lane": "ct", "script": "res://world/pois/bodies/ct/tools/one_outbuilding.gd", "half": [2.6, 2.6], "height": 4.0, "spot": [0.0, 2.2]}


static func make(out: String, s: int, more := {}) -> Dictionary:
	var spec := PoiBody.spec_of(KIND, s, String(more.get("biome", "temperate_meadow")), String(more.get("culture", "hearthfolk")), {"state": "occupied", "keep_canvas": true, "out": out}.merged(more, true))
	return PoiBody.make(spec, bool(more.get("seen", false)))
