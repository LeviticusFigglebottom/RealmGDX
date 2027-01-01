extends Control
## A page of the hub that is a list of doors: one line for each book, or for each page of the whole book. The line says what is behind it.
##   lines -> [{id, title, says, press: Callable, node: String}]; a line whose page is not there is not in the list.

const Page := preload("res://ui/screens/hub_page.gd")
const PadNav := preload("res://ui/kit/pad_nav.gd")

var page_material := "manuscript"
var page_culture_skin := false
var viewport_h_override := 0
var player_slot := 0
var held := false
var active_skin_id := "hearthfolk"
var active_rot_ground := false
var active_theme: Theme = null
var text_scale := 1.0
var title := ""
var lines := Callable()

var _col: VBoxContainer


func _ready() -> void:
	_ensure_ui()


func _ensure_ui() -> void:
	if _col != null:
		return
	var frame := MarginContainer.new()
	frame.name = "ShelfFrame"
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	Page.bare_frame(frame)
	add_child(frame)
	var well: Dictionary = Page.well("ShelfWell", "InnerRecessPanel", 4)
	(well["scroll"] as Control).name = "ShelfScroll"
	_col = well["list"]
	_col.name = "ShelfLines"
	frame.add_child(well["panel"] as Control)


func set_player_slot(p_slot: int, _actor := -1) -> void:
	player_slot = p_slot


func apply_skin(culture: String, _dark := false, rot := false, p_scale := 1.0, _h := 0) -> Dictionary:
	_ensure_ui()
	active_skin_id = culture
	active_rot_ground = rot
	text_scale = p_scale
	active_theme = Page.resolve_theme(page_material, false, null, text_scale)
	theme = active_theme
	refresh()
	return {}


func page_theme() -> Theme:
	return active_theme


func page_title() -> String:
	return title


func page_subtitle() -> String:
	return ""


func refresh() -> void:
	_ensure_ui()
	for c: Node in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	if not lines.is_valid():
		return
	for l: Dictionary in lines.call():
		var b := Button.new()
		b.name = String(l["node"])
		b.text = String(l["title"]) + ("\n" + String(l["says"]) if String(l.get("says", "")) != "" else "")
		b.tooltip_text = String(l.get("key", ""))
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(l["press"] as Callable)
		_col.add_child(b)
		Page.list_row(b, active_theme, text_scale, false)
