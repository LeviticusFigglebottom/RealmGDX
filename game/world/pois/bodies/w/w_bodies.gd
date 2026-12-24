extends RefCounted
## Lane W's bodies among the 88 kinds of place (docs/cloud/PLACE_BODIES.md): which there are, and how one is grown from
## its spec {kind, seed, state, culture, biome, gore, cause, era, extras, used} exactly as PoiSetpieceGrammar grows a set
## piece (the ruin cut, the land's weather, the footing, the floater sweep). Pure; any thread.

const DIR := "res://world/pois/bodies/w/"
const KINDS: Array[String] = ["beehive_garden", "caravanserai", "charcoal_burners_clearing", "fishing_weir", "floodgate",
	"obsidian_quarry", "peat_cuttings", "salt_pans", "toll_bridge", "troll_bridge", "waterhole", "woodcutters_camp"]


static func script_of(kind: String) -> GDScript:
	return load(DIR + kind + ".gd") as GDScript if kind in KINDS else null


## {canvas, parts: [{... of parts(), canvas}], floaters, solid}: solid counts the voxels before the sweep.
static func grow(spec: Dictionary) -> Dictionary:
	var scr := script_of(String(spec["kind"]))
	var k := scr.get_script_constant_map()
	var ground := String(k["GROUND"])
	var foot := float(k.get("FOOTING", 1.0))
	if ground in ["channel", "bridge"]:
		foot = float((spec.get("extras", {}) as Dictionary).get("drop_m", 2.5)) + 1.0
	var c := _canvas(spec, k["HALF"], float(k["HEIGHT"]), foot)
	scr.call(&"draw", c, spec)
	PoiSetpieceGrammar._state_pass(c, spec)
	PoiSetpieceGrammar._biome_pass(c, spec)
	c.footing()
	c.clear_border()
	var solid := c.vol.get_data().size() - c.vol.get_data().count(0)
	var lost := c.sweep_floaters()
	var parts: Array = []
	if (scr as Object).has_method(&"parts"):
		for row: Dictionary in scr.call(&"parts", spec):
			var pc := _canvas(spec, row["half"], float(row["height"]), float(row.get("footing", 0.5)))
			scr.call(&"draw_part", String(row["name"]), pc, spec)
			var r := row.duplicate()
			r["canvas"] = pc
			parts.append(r)
	return {"canvas": c, "parts": parts, "floaters": lost, "solid": solid, "ground": ground}


static func _canvas(spec: Dictionary, half: Vector2, height: float, foot: float) -> PoiCanvas:
	var style := PoiStyle.make(String(spec.get("culture", "")), String(spec.get("biome", "")))
	return PoiCanvas.new(style, half, height, foot, int(spec["seed"]), String(spec.get("state", "occupied")), String(spec.get("gore", "low")))
