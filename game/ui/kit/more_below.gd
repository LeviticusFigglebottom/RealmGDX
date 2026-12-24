extends Control
## "More below": a fade over the foot of a scrolling column while there is more to scroll to, so a page cut by its
## window reads as a page that goes on, not as a broken one.
##   MoreBelow.attach(scroll, ground)      # ground: the colour the column lies on
## It adds itself inside the scroll container as a top-level overlay that follows the container's rectangle.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const HEIGHT := 52.0
const BAR_ROOM := 16.0

var _scroll: ScrollContainer
var _fade: TextureRect
var _label: Label


static func attach(scroll: ScrollContainer, ground: Color, text := ScreenWords.w("hud.more_below")) -> Control:
	var m: Control = new()
	m._scroll = scroll
	m._build(ground, text)
	# A ScrollContainer lays out one child only; an internal child of its scroll bar's parent would be clipped or
	# scrolled, so the overlay rides on the vertical scroll bar and is placed from the container's own rectangle.
	scroll.get_v_scroll_bar().add_child(m)
	return m


func _build(ground: Color, text: String) -> void:
	name = "MoreBelow"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade = TextureRect.new()
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g.colors = PackedColorArray([Color(ground, 0.0), Color(ground, 0.9), Color(ground, 1.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2.ZERO
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 64
	_fade.texture = gt
	_fade.stretch_mode = TextureRect.STRETCH_SCALE
	_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)
	_label = Label.new()
	_label.text = text
	_label.theme_type_variation = &"SubtitleLabel"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_label)
	visible = false


func _process(_dt: float) -> void:
	var bar := _scroll.get_v_scroll_bar()
	var more := bar.max_value - bar.page > bar.value + 6.0
	if visible != more:
		visible = more
	if more:
		var w := _scroll.size.x - BAR_ROOM
		position = Vector2(-bar.position.x, _scroll.size.y - HEIGHT - bar.position.y)
		size = Vector2(w, HEIGHT)
