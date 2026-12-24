extends RefCounted
## Lane DG's old graves, ruins and fields of the dead among the 88 kinds of place (docs/cloud/PLACE_BODIES.md): which there
## are and how one is grown from its spec {kind, seed, state, culture, biome, gore, cause, era, extras, used}, exactly as
## PoiSetpieceGrammar grows a set piece (the land's weather, the footing, the floater sweep). A kind's row (its half
## extents, height, ground, states, hooks) is data/surfacing/bodies/dg.json. Pure; any thread.

const ROWS_REL := "surfacing/bodies/dg.json"
const DIR := "res://world/pois/bodies/dg/"


static func rows() -> Dictionary:
	return PoiStyle._json(ROWS_REL).get("bodies", {})


static func script_of(kind: String) -> GDScript:
	return load(DIR + kind + ".gd") as GDScript if rows().has(kind) else null


static func canvas(spec: Dictionary) -> PoiCanvas:
	var row: Dictionary = rows()[String(spec["kind"])]
	var half: Array = row["half"]
	var style := PoiStyle.make(String(spec.get("culture", "")), String(spec.get("biome", "")))
	return PoiCanvas.new(style, Vector2(float(half[0]), float(half[1])), float(row["height"]), float(row.get("footing", 1.0)),
		int(spec["seed"]), String(spec.get("state", "abandoned")), String(spec.get("gore", "low")))


## {canvas, floaters, solid}: solid counts the voxels before the sweep.
static func grow(spec: Dictionary) -> Dictionary:
	var c := canvas(spec)
	script_of(String(spec["kind"])).call(&"draw", c, spec)
	PoiSetpieceGrammar._state_pass(c, spec)
	PoiSetpieceGrammar._biome_pass(c, spec)
	c.footing()
	c.clear_border()
	var data := c.vol.get_data()
	var solid := data.size() - data.count(0)
	var lost := c.sweep_floaters()
	return {"canvas": c, "floaters": lost, "solid": solid}
