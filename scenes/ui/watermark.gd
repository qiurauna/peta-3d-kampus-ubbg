extends CanvasLayer

func _ready() -> void:
	layer = 100
	var l := Label.new()
	l.text = "Muhammad Rizqi Teruna"
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.modulate.a = 0.6
	add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
