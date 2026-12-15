extends RefCounted
## Shared UI numbers (docs/UI_GODOT_AUDIT_SPEC.md section 3). Everything is in design units (du): the canvas is
## always 900 du tall (project stretch canvas_items / keep_height), its width follows the window's aspect.
## Stateless; no player singletons.

const CANVAS_H := 900.0
const CANVAS_W_16_9 := 1600.0
## Safe margin from every canvas edge. 32 du = 25.6 px at 1280x720, so the 20 px gate holds at every size.
const SAFE := 32.0
## Floors at text size 1.0 (du). The label floor is 12, not 11: at 1280x720 (0.8 px per du) an 11 du Cinzel
## label is 8.8 px and breaks up; 12 du is 9.6 px and holds.
const FLOOR_LABEL := 12
const FLOOR_BODY := 16
const FLOOR_HUD_NUMBER := 13
const CAPTION_FONT := 18
const PROMPT_FONT := 16
## HUD clusters stop growing at this text scale (a 1.75x compass would cover the world).
const HUD_TEXT_SCALE_MAX := 1.35

const LAYER_HUD := 10
const LAYER_HINT := 12
const LAYER_CAPTION := 14
const LAYER_DIALOGUE := 20
const LAYER_WINDOW := 30
const LAYER_PAUSE := 40
const LAYER_FADE := 50
const LAYER_DEV := 60


static func text_scale(raw: float) -> float:
	return clampf(raw, 0.85, 1.75)


static func hud_text_scale(raw: float) -> float:
	return clampf(raw, 0.85, HUD_TEXT_SCALE_MAX)


static func font(base_du: float, scale: float = 1.0, floor_du: int = FLOOR_LABEL) -> int:
	return maxi(floor_du, int(round(base_du * text_scale(scale))))


## The canvas size in du for a viewport; never smaller than a sane floor (headless roots report 0x0).
static func canvas_size(vp: Viewport) -> Vector2:
	if vp != null:
		var sz := vp.get_visible_rect().size
		if is_finite(sz.x) and is_finite(sz.y) and sz.x >= 320.0 and sz.y >= 240.0:
			return sz
	return Vector2(CANVAS_W_16_9, CANVAS_H)


## The rect HUD clusters anchor to: the safe rect, held to 16:9 in the middle of wider canvases unless `full`.
static func hud_frame(canvas: Vector2, full: bool = false) -> Rect2:
	var w := canvas.x if full else minf(canvas.x, canvas.y * 16.0 / 9.0)
	var x0 := (canvas.x - w) * 0.5
	return Rect2(x0 + SAFE, SAFE, w - 2.0 * SAFE, canvas.y - 2.0 * SAFE)


static func safe_rect(canvas: Vector2) -> Rect2:
	return Rect2(SAFE, SAFE, canvas.x - 2.0 * SAFE, canvas.y - 2.0 * SAFE)


## Window size: the wanted maximum, shrunk to the safe canvas.
static func window_size(canvas: Vector2, max_size: Vector2) -> Vector2:
	var s := safe_rect(canvas).size
	return Vector2(minf(max_size.x, s.x), minf(max_size.y, s.y))
