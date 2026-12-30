class_name SettlementStall
extends Node3D
## Lane N: a market stall of the country's places. Its frame, its counter and what stands beside it are the site's (the dress
## mesh); its wares, the lantern and the cloth over a shut counter are here, so that a stall is laid out and lit while its own
## keeper stands behind it and at no other time. SettlementCrowd says so (`lay`, from its sweep); until it does, and for a
## stall nobody keeps, the cloth lies over the board. Nothing is saved: it follows from where the keeper is.
##
## The parts are DressProps' (stall_frame, stall_wares, stall_cover); the ground a stall takes and its collision are still those of
## VoxelCraft's market_stall, which the home valley draws whole.

const TYPE := "market_stall"
const GROUP := &"settlement_stalls"
## Never seen laid out from farther off than its keeper is drawn (SettlementCrowd.TIER_B_M is 120).
const RANGE_M := 105.0
const TRADES := 3
## Where its keeper stands, in the stall's own axes (+Z is its front): behind the counter, under the awning; and where he comes in.
const KEEP_AT := Vector2(0.0, -0.8)
const BEHIND := Vector2(0.0, -2.0)

## Planted fault for the tests: "lit" (once laid out it stays so, whoever goes).
static var planted := ""

var laid := false


## Whether the site's part is a stall of this kind.
static func is_stall(part: Dictionary) -> bool:
	return String(part.get("type", "")) == TYPE and String(part.get("kind", "")) == "prop"


## On a site's worker: the frame into `batch`, the rest as a node of its own under `node`.
static func stand(node: Node3D, xf: Transform3D, seed_v: int, parts: Callable, visuals: bool, batch: Object, mat: Material, glow_mat: Material, ups: Variant) -> SettlementStall:
	var s := SettlementStall.new()
	s.name = "Stall"
	s.transform = xf
	s.add_to_group(GROUP)
	node.add_child(s, true)
	if not visuals:
		return s
	for sa: Array in (parts.call("stall_frame", posmod(seed_v, TRADES)) as Dictionary)["arrays"]:
		batch.call(&"add_arrays", sa[0], xf, bool(sa[1]))
	for what: String in ["stall_wares", "stall_cover"]:
		var pf: Dictionary = parts.call(what, posmod(seed_v, TRADES) if what == "stall_wares" else 0)
		var mi := MeshInstance3D.new()
		mi.name = "Wares" if what == "stall_wares" else "Cover"
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = RANGE_M
		mi.visible = what == "stall_cover"
		var own := RegionSites.Kit.Batch.new()
		for sb: Array in pf["arrays"]:
			own.add_arrays(sb[0] as Array, Transform3D.IDENTITY, bool(sb[1]))
		RegionPager.pend_mesh(mi, RegionPager.batch_surfaces(own, mat, glow_mat), ups)
		s.add_child(mi)
		for l: Dictionary in pf.get("lights", []):
			var ol := OmniLight3D.new()
			ol.light_color = l["color"]
			ol.light_energy = float(l["energy"])
			ol.omni_range = float(l["range"])
			ol.shadow_enabled = false
			ol.distance_fade_enabled = true
			ol.distance_fade_begin = VoxelOverworld.LIGHT_FADE_M
			ol.distance_fade_length = 10.0
			ol.position = l["pos"]
			ol.add_to_group(VoxelOverworld.WINDOW_LIGHTS)
			mi.add_child(ol)
	return s


## Its wares are out and its lantern burns, or the cloth lies over it.
func lay(on: bool) -> void:
	if laid == on or (planted == "lit" and laid):
		return
	laid = on
	for c: Node in get_children():
		(c as Node3D).visible = on == (String(c.name) == "Wares")
