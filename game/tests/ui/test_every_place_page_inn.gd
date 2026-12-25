extends "res://tests/ui/test_every_place_page.gd"
## The inn: its pause menu, the hearth and tale tables, a talk, the folio. See test_every_place_page.gd for what is asked of each.
##   godot --headless --path game --script res://tests/ui/test_every_place_page_inn.gd   (exit = failures)


func _init() -> void:
	place = "inn"
