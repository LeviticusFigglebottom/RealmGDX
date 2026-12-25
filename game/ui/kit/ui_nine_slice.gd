extends StyleBox
## A nine-slice StyleBox for the checked-in UI art (game/ui/textures). Unlike StyleBoxTexture it draws a 2 px per
## du texture at du size (sharp at 3840x2160), repeats edge strips a whole number of times (pearls and rivets
## never cut mid-pattern) and lays the ground as a separate 256 du tile, so no grid shows in the centre.

@export var texture: Texture2D
## du per texture pixel (0.5 for the 2x art).
@export var tex_scale: float = 0.5
## Slice margins in du: left, top, right, bottom.
@export var margin: Vector4 = Vector4.ZERO
## Edge strip period in du; 0 stretches the strip.
@export var period: float = 0.0
## Which edge strips repeat: top/bottom strips along x, left/right strips along y. Off = stretch that strip.
@export var tile_x: bool = true
@export var tile_y: bool = true
## Optional tiling ground drawn under the frame instead of the texture's own centre.
@export var ground: Texture2D
@export var ground_scale: float = 0.5
@export var ground_inset: float = 0.0
## Flat colour laid under the ground tile (alpha 0 = none). With it, `ground` may be a grey detail overlay.
@export var ground_color: Color = Color(0, 0, 0, 0)
## Tint for the ground tile alone (the frame keeps `modulate`).
@export var ground_modulate: Color = Color.WHITE
## Optional other textures for the four corners (top-left, top-right, bottom-left, bottom-right), same layout as
## `texture`; null entries keep `texture`. `corner_modulates` tints them. (The goblin skin's stolen corners.)
@export var corner_textures: Array[Texture2D] = []
@export var corner_modulates: PackedColorArray = PackedColorArray()
@export var draw_center: bool = true
@export var modulate: Color = Color.WHITE
## Uniform draw scale for the whole slice (HUD text scale).
@export var scale: float = 1.0
## Grow the drawn rect past the control (du): left, top, right, bottom.
@export var expand: Vector4 = Vector4.ZERO


func _get_minimum_size() -> Vector2:
	return Vector2.ZERO


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if texture == null:
		return
	var r := Rect2(rect.position - Vector2(expand.x, expand.y), rect.size + Vector2(expand.x + expand.z, expand.y + expand.w))
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var tex_rid := texture.get_rid()
	var tsz := Vector2(texture.get_width(), texture.get_height())
	var ml := margin.x * scale
	var mt := margin.y * scale
	var mr := margin.z * scale
	var mb := margin.w * scale
	# Shrink margins together when the rect is smaller than the corners.
	var kx := 1.0 if ml + mr <= r.size.x or ml + mr <= 0.0 else r.size.x / (ml + mr)
	var ky := 1.0 if mt + mb <= r.size.y or mt + mb <= 0.0 else r.size.y / (mt + mb)
	var k := minf(kx, ky)
	ml *= k; mr *= k; mt *= k; mb *= k
	var sl := margin.x / tex_scale
	var st := margin.y / tex_scale
	var sr := margin.z / tex_scale
	var sb := margin.w / tex_scale
	var xs := [r.position.x, r.position.x + ml, r.end.x - mr, r.end.x]
	var ys := [r.position.y, r.position.y + mt, r.end.y - mb, r.end.y]
	var sxs := [0.0, sl, tsz.x - sr, tsz.x]
	var sys := [0.0, st, tsz.y - sb, tsz.y]
	var own_ground := ground != null or ground_color.a > 0.0
	if own_ground and draw_center:
		var garea := Rect2(r.position + Vector2(ground_inset, ground_inset) * scale,
				r.size - Vector2(ground_inset, ground_inset) * 2.0 * scale)
		if ground_color.a > 0.0 and garea.size.x > 0.0 and garea.size.y > 0.0:
			RenderingServer.canvas_item_add_rect(to_canvas_item, garea, ground_color * Color(1, 1, 1, modulate.a))
		if ground != null:
			_draw_ground(to_canvas_item, garea)
	for row in 3:
		for col in 3:
			var dst := Rect2(xs[col], ys[row], xs[col + 1] - xs[col], ys[row + 1] - ys[row])
			var src := Rect2(sxs[col], sys[row], sxs[col + 1] - sxs[col], sys[row + 1] - sys[row])
			if dst.size.x <= 0.01 or dst.size.y <= 0.01 or src.size.x <= 0.01 or src.size.y <= 0.01:
				continue
			var mid_x := col == 1
			var mid_y := row == 1
			if mid_x and mid_y:
				if not draw_center or own_ground:
					continue
				RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item, dst, tex_rid, src, modulate)
				continue
			if not mid_x and not mid_y and not corner_textures.is_empty():
				var ci := (0 if row == 0 else 2) + (0 if col == 0 else 1)
				var ct: Texture2D = corner_textures[ci] if ci < corner_textures.size() else null
				if ct != null:
					var cm := corner_modulates[ci] if ci < corner_modulates.size() else modulate
					RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item, dst, ct.get_rid(), src, cm)
					continue
			var nx := 1
			var ny := 1
			if period > 0.0:
				if mid_x and tile_x:
					nx = maxi(1, int(round(dst.size.x / (period * scale))))
				if mid_y and tile_y:
					ny = maxi(1, int(round(dst.size.y / (period * scale))))
			var step := Vector2(dst.size.x / nx, dst.size.y / ny)
			for iy in ny:
				for ix in nx:
					RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item,
							Rect2(dst.position + Vector2(step.x * ix, step.y * iy), step), tex_rid, src, modulate)


func _draw_ground(item: RID, area: Rect2) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return
	var rid := ground.get_rid()
	var gsz := Vector2(ground.get_width(), ground.get_height())
	var tile := gsz * ground_scale
	var y := 0.0
	while y < area.size.y - 0.01:
		var h := minf(tile.y, area.size.y - y)
		var x := 0.0
		while x < area.size.x - 0.01:
			var w := minf(tile.x, area.size.x - x)
			RenderingServer.canvas_item_add_texture_rect_region(item, Rect2(area.position + Vector2(x, y), Vector2(w, h)),
					rid, Rect2(Vector2.ZERO, Vector2(w, h) / ground_scale), ground_modulate * modulate)
			x += tile.x
		y += tile.y
