class_name CutPanel
extends PanelContainer

func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.make_panel_style())
