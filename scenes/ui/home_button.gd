extends CanvasLayer

# Ikon rumah digambar lewat kode, tanpa file gambar
class HomeIcon extends Control:
	func _draw():
		var c = Color("#333333")
		var s = size
		var cx = s.x / 2.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx, s.y * 0.14),
			Vector2(s.x * 0.88, s.y * 0.48),
			Vector2(s.x * 0.12, s.y * 0.48)]), c)
		draw_rect(Rect2(s.x * 0.24, s.y * 0.48, s.x * 0.52, s.y * 0.36), c)
		draw_rect(Rect2(s.x * 0.43, s.y * 0.62, s.x * 0.14, s.y * 0.22), Color.WHITE)

var root: PanelContainer
var tween: Tween
var revealed: bool = false

func _ready():
	layer = 4
	add_to_group("blocks_camera")
	_build_ui()
	visible = false

# Dipanggil kamera: sentuhan di atas tombol ini tidak memutar peta
func blocks_point(pos: Vector2) -> bool:
	return visible and root.get_global_rect().has_point(pos)

# Tombol baru muncul setelah peta utama tampil
func _process(_delta):
	if revealed:
		return
	var s = get_tree().current_scene
	if s and s.get_node_or_null("CameraRig"):
		revealed = true
		set_process(false)
		_reveal()

func _reveal():
	root.modulate.a = 0.0
	visible = true
	var tw = create_tween()
	tw.tween_interval(0.3)
	tw.tween_property(root, "modulate:a", 1.0, 0.4)

func _on_pressed():
	var rig = get_tree().current_scene.get_node_or_null("CameraRig")
	if rig and rig.has_method("reset_view"):
		rig.reset_view()
	root.pivot_offset = root.size / 2.0
	if tween:
		tween.kill()
	root.scale = Vector2(0.88, 0.88)
	tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(root, "scale", Vector2.ONE, 0.3)

func _build_ui():
	root = PanelContainer.new()
	root.anchor_left = 1.0
	root.anchor_right = 1.0
	root.anchor_top = 0.0
	root.anchor_bottom = 0.0
	root.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.offset_left = -30.0
	root.offset_right = -30.0
	root.offset_top = 450.0
	root.offset_bottom = 450.0
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.set_corner_radius_all(50)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	sb.shadow_size = 6
	sb.shadow_color = Color(0, 0, 0, 0.25)
	root.add_theme_stylebox_override("panel", sb)
	add_child(root)

	var icon = HomeIcon.new()
	icon.custom_minimum_size = Vector2(52, 52)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(icon)

	# Tombol transparan di atas ikon untuk menerima ketukan
	var btn = Button.new()
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	btn.pressed.connect(_on_pressed)
	root.add_child(btn)
