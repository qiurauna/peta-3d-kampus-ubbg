extends CanvasLayer
class_name LabelToggle

const ON_COLOR := Color("#E8601C")
const OFF_COLOR := Color("#CFCBC5")
const KNOB_OFF_X := 6.0
const KNOB_ON_X := 50.0

var root: PanelContainer
var knob: Panel
var track_style: StyleBoxFlat
var is_on: bool = false
var tween: Tween

func _ready():
	layer = 4
	add_to_group("blocks_camera")
	_build_ui()
	_apply(Marker.labels_on, false)

# Dipanggil kamera: sentuhan di atas tombol ini tidak memutar peta
func blocks_point(pos: Vector2) -> bool:
	return root.get_global_rect().has_point(pos)

func _on_pressed():
	_apply(not is_on, true)

func _apply(on: bool, animate: bool):
	is_on = on
	Marker.labels_on = on
	var x = KNOB_ON_X if on else KNOB_OFF_X
	var col = ON_COLOR if on else OFF_COLOR
	if tween:
		tween.kill()
	if animate:
		tween = create_tween().set_parallel(true)
		tween.set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(knob, "position:x", x, 0.3)
		tween.tween_property(track_style, "bg_color", col, 0.25)
	else:
		knob.position.x = x
		track_style.bg_color = col

func _box(color: Color, radius: int, mx: int, my: int) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = mx
	sb.content_margin_right = mx
	sb.content_margin_top = my
	sb.content_margin_bottom = my
	return sb

func _build_ui():
	root = PanelContainer.new()
	root.anchor_left = 1.0
	root.anchor_right = 1.0
	root.anchor_top = 0.0
	root.anchor_bottom = 0.0
	root.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.offset_left = -30.0
	root.offset_right = -30.0
	root.offset_top = 330.0
	root.offset_bottom = 330.0
	var sb = _box(Color.WHITE, 40, 26, 12)
	sb.shadow_size = 6
	sb.shadow_color = Color(0, 0, 0, 0.25)
	root.add_theme_stylebox_override("panel", sb)
	add_child(root)

	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hb)

	var txt = Label.new()
	txt.text = "Label"
	txt.add_theme_font_size_override("font_size", 30)
	txt.add_theme_color_override("font_color", Color("#333333"))
	txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(txt)

	var track = Panel.new()
	track.custom_minimum_size = Vector2(96, 52)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track_style = _box(OFF_COLOR, 26, 0, 0)
	track.add_theme_stylebox_override("panel", track_style)
	hb.add_child(track)

	knob = Panel.new()
	knob.custom_minimum_size = Vector2(40, 40)
	knob.size = Vector2(40, 40)
	knob.position = Vector2(KNOB_OFF_X, 6.0)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob.add_theme_stylebox_override("panel", _box(Color.WHITE, 20, 0, 0))
	track.add_child(knob)

	# Tombol transparan di atas semuanya untuk menerima ketukan
	var btn = Button.new()
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	btn.pressed.connect(_on_pressed)
	root.add_child(btn)
