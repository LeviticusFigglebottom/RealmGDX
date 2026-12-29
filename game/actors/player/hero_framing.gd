class_name HeroFraming
extends RefCounted
## How the third-person lens frames the hero (lane prod-motion; the lead, 23 December: the whole man with ground under
## his feet, his head about the middle, the foe ahead free). The lens used to look 5.7 degrees above its boom line whatever
## the pitch, and his soles sat on the lower edge. Now it looks above the line only as far as his feet allow.
## Pure: no state, no nodes. All lengths in metres, angles in radians; the vertical field of view is the same at 16:9 and 21:9.

const FEET_AIM := 0.10            # share of the frame's height kept free under his soles
const FEET_LEAST := 0.06          # and what a check holds it to
const DOWN_MOST := -0.12          # no further down than this from the boom line
const SHORT_M := Vector2(1.6, 2.2)     # a boom this short (a low roof, a wall) cannot show his feet: the profile's own angle, eased in between


## How far below the lens's boom line his soles are: pivot `h` over them, the boom `d` long at `pitch` (down is negative),
## the lens raised `lift` more by the ground behind him.
static func soles_below(pitch: float, h: float, d: float, lift := 0.0) -> float:
	return atan2(h - d * sin(pitch) + lift, maxf(d * cos(pitch), 0.01)) + pitch


## The angle the lens looks above its boom line: `most` (the profile's), or less. `h`, `d` and `lift` as they are drawn
## (body scale in them).
static func look_above(most: float, pitch: float, h: float, d: float, lift: float, fov_deg: float, body_scale := 1.0) -> float:
	var room := atan((1.0 - 2.0 * FEET_AIM) * tan(deg_to_rad(fov_deg) * 0.5))
	var near := smoothstep(SHORT_M.x, SHORT_M.y, d / maxf(body_scale, 0.01))
	return lerpf(most, clampf(room - soles_below(pitch, h, d, lift), minf(DOWN_MOST, most), most), near)


## Where a point `up` metres over his soles is in the frame, 0 at the top edge, 1 at the bottom.
static func row(up: float, above: float, pitch: float, h: float, d: float, lift: float, fov_deg: float) -> float:
	return 0.5 + 0.5 * tan(soles_below(pitch, h - up, d, lift) + above) / tan(deg_to_rad(fov_deg) * 0.5)
