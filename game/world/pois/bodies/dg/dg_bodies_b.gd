extends RefCounted
## Eight bodies among the 88 kinds of place (docs/cloud/PLACE_BODIES.md, docs/cloud/dg/BODIES_B.md): which there are,
## read from their rows (data/surfacing/bodies/dg_b.json), and how one is grown from its spec
## {kind, seed, state, culture, biome, gore, cause, era, extras, used} just as PoiSetpieceGrammar grows a set piece:
## the body, the land's weather, the footing, the floater sweep. Pure; any thread.

const ROWS := "surfacing/bodies/dg_b.json"
const DIR := "res://world/pois/bodies/dg/"


static func rows() -> Dictionary:
	return PoiStyle._json(ROWS).get("bodies", {})


static func script_of(kind: String) -> GDScript:
	return load(DIR + kind + ".gd") as GDScript if rows().has(kind) else null


## Where the ground lies under a column, in layers of the canvas (c.gy: dry level ground; less: the bed under water).
## The row's `water`: {edge: dry from this z on, bed: m under the level, level: m of the water}. "" no water.
static func bed_layer(c: PoiCanvas, row: Dictionary, k: int) -> int:
	var w: Dictionary = row.get("water", {})
	if w.is_empty():
		return c.gy
	var z := (float(k - c.cz) + 0.5) * PoiCanvas.S
	var t := clampf((float(w["edge"]) - z) / float(w.get("shelf", 3.0)), 0.0, 1.0)
	return c.gy - int(roundf(float(w["bed"]) * t * t * (3.0 - 2.0 * t) * PoiCanvas.INV))


## {canvas, parts: [{... of parts(), canvas}], floaters, solid, row}
static func grow(spec: Dictionary) -> Dictionary:
	var kind := String(spec["kind"])
	var row: Dictionary = rows()[kind]
	var scr := script_of(kind)
	var c := canvas_of(spec, Vector2(float(row["half"][0]), float(row["half"][1])), float(row["height"]), float(row.get("footing", 1.0)))
	scr.call(&"draw", c, spec)
	PoiSetpieceGrammar._biome_pass(c, spec)
	c.footing()
	c.clear_border()
	var data := c.vol.get_data()
	var solid := data.size() - data.count(0)
	var lost := c.sweep_floaters()
	var parts: Array = []
	if (scr as Object).has_method(&"parts"):
		for p: Dictionary in scr.call(&"parts", spec):
			# Where it hangs is a hook the standing body left: `part:<name>`. None, and it is gone (stolen, fallen).
			var at: Variant = null
			for hk: Dictionary in c.hooks:
				if String(hk["kind"]) == "part:" + String(p["name"]):
					at = hk["pos"]
			if at == null:
				continue
			var pc := canvas_of(spec, p["half"], float(p["height"]), float(p.get("footing", 0.5)))
			scr.call(&"draw_part", String(p["name"]), pc, spec)
			var r := p.duplicate()
			r["canvas"] = pc
			r["at"] = at
			parts.append(r)
	return {"canvas": c, "parts": parts, "floaters": lost, "solid": solid, "row": row}


static func canvas_of(spec: Dictionary, half: Vector2, height: float, foot: float) -> PoiCanvas:
	var style := PoiStyle.make(String(spec.get("culture", "")), String(spec.get("biome", "")))
	return PoiCanvas.new(style, half, height, foot, int(spec["seed"]), String(spec.get("state", "abandoned")), String(spec.get("gore", "low")))
