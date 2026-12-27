extends CanvasLayer
class_name DenahViewer

const MAX_ZOOM := 6.0
const FOCUS_ZOOM := 2.2        # zoom awal saat denah dibuka (menuju pin)
const DOUBLE_TAP_ZOOM := 3.0
const PIN_SCALE := 1.4

var root: Control
var view: Control
var content: Control
var tex_rect: TextureRect
var pin: DenahPin
var title_lbl: Label
var hint_chip: PanelContainer

var vp_size: Vector2 = Vector2(1080, 2400)
var base_size: Vector2 = Vector2(1080, 810)
var pin_base: Vector2 = Vector2.ZERO
var has_pin: bool = true
var zoom: float = 1.0
var is_open: bool = false
var open_time: float = 0.0

var view_tween: Tween
var fade_tween: Tween
var hint_tween: Tween

# Sentuhan dan mouse
var touches: Dictionary = {}
var last_center: Vector2 = Vector2.ZERO
var last_dist: float = 0.0
var gesture_max: int = 0
var gesture_moved: bool = false
var press_pos: Vector2 = Vector2.ZERO
var press_time: float = 0.0
var last_tap_time: float = -10.0
var last_tap_pos: Vector2 = Vector2.ZERO
var mouse_down: bool = false

func _ready():
	layer = 12
	add_to_group("blocks_camera")
	_build_ui()
	root.visible = false
	set_process_input(false)

# Dipanggil kamera: saat penampil terbuka, peta di belakang tidak bergerak
func blocks_point(_pos: Vector2) -> bool:
	return is_open

# pos.x < 0 berarti tanpa pin (dipakai untuk foto biasa)
func open(tex: Texture2D, pos: Vector2, title: String):
	if is_open or tex == null:
		return
	is_open = true
	open_time = Time.get_ticks_msec() / 1000.0
	touches.clear()
	mouse_down = false
	last_tap_time = -10.0
	if view_tween:
		view_tween.kill()
	if fade_tween:
		fade_tween.kill()
	if hint_tween:
		hint_tween.kill()
	vp_size = get_viewport().get_visible_rect().size
	has_pin = pos.x >= 0.0
	if has_pin:
		# Denah: kanvas 1024 x 768, posisi pin dihitung dari kanvas itu
		base_size = Vector2(vp_size.x, vp_size.x * 0.75)
		pin_base = pos * (base_size.x / 1024.0)
	else:
		# Foto: ukuran mengikuti rasio gambar aslinya
		var ts = tex.get_size()
		var ratio = 0.75
		if ts.x > 0.0:
			ratio = ts.y / ts.x
		base_size = Vector2(vp_size.x, vp_size.x * ratio)
		pin_base = Vector2.ZERO
	pin.visible = has_pin
	tex_rect.texture = tex
	content.size = base_size
	title_lbl.text = title
	zoom = 1.0
	content.position = _clamp_pos(Vector2.ZERO, 1.0)
	_apply_view()
	root.visible = true
	set_process_input(true)
	root.modulate.a = 0.0
	hint_chip.modulate.a = 0.0
	fade_tween = create_tween()
	fade_tween.set_trans(Tween.TRANS_CUBIC)
	fade_tween.set_ease(Tween.EASE_OUT)
	fade_tween.tween_property(root, "modulate:a", 1.0, 0.2)
	fade_tween.tween_callback(_after_open)
	hint_tween = create_tween()
	hint_tween.tween_interval(0.7)
	hint_tween.tween_property(hint_chip, "modulate:a", 1.0, 0.3)
	hint_tween.tween_interval(3.0)
	hint_tween.tween_property(hint_chip, "modulate:a", 0.0, 0.5)

func close():
	if not is_open:
		return
	is_open = false
	touches.clear()
	mouse_down = false
	if view_tween:
		view_tween.kill()
	if hint_tween:
		hint_tween.kill()
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween()
	fade_tween.set_trans(Tween.TRANS_CUBIC)
	fade_tween.set_ease(Tween.EASE_IN)
	fade_tween.tween_property(root, "modulate:a", 0.0, 0.2)
	fade_tween.tween_callback(_on_closed)

func _on_closed():
	root.visible = false
	set_process_input(false)
	tex_rect.texture = null

# Denah langsung zoom ke pin, foto dibiarkan tampil utuh
func _after_open():
	if has_pin:
		_focus_pin()

func _focus_pin():
	_animate_view(FOCUS_ZOOM, _focus_pos(FOCUS_ZOOM), 0.45)

func _focus_pos(z: float) -> Vector2:
	return _clamp_pos(vp_size / 2.0 - pin_base * z, z)

# ---------- Tampilan (zoom dan geser) ----------
func _clamp_pos(p: Vector2, z: float) -> Vector2:
	var sz = base_size * z
	var x: float
	var y: float
	if sz.x <= vp_size.x:
		x = (vp_size.x - sz.x) / 2.0
	else:
		x = clampf(p.x, vp_size.x - sz.x, 0.0)
	if sz.y <= vp_size.y:
		y = (vp_size.y - sz.y) / 2.0
	else:
		y = clampf(p.y, vp_size.y - sz.y, 0.0)
	return Vector2(x, y)

func _apply_view():
	content.scale = Vector2(zoom, zoom)
	# Ukuran pin tetap sama di semua zoom
	pin.scale = Vector2.ONE * (PIN_SCALE / zoom)
	pin.position = pin_base - Vector2(0, pin.lift * pin.scale.y)

func _set_view(z: float, p: Vector2):
	zoom = z
	content.position = _clamp_pos(p, z)
	_apply_view()

func _animate_view(target_zoom: float, target_pos: Vector2, dur: float = 0.35):
	if view_tween:
		view_tween.kill()
	view_tween = create_tween()
	view_tween.set_trans(Tween.TRANS_CUBIC)
	view_tween.set_ease(Tween.EASE_OUT)
	view_tween.tween_method(_view_step.bind(zoom, content.position, target_zoom, target_pos), 0.0, 1.0, dur)

func _view_step(t: float, z0: float, p0: Vector2, tz: float, tp: Vector2):
	_set_view(lerpf(z0, tz, t), p0.lerp(tp, t))

func _zoom_at(p: Vector2, new_zoom: float):
	var q = (p - content.position) / zoom
	_set_view(new_zoom, p - q * new_zoom)

func _toggle_zoom(p: Vector2):
	if zoom > 1.5:
		_animate_view(1.0, Vector2.ZERO)
	else:
		var q = (p - content.position) / zoom
		_animate_view(DOUBLE_TAP_ZOOM, p - q * DOUBLE_TAP_ZOOM)

# ---------- Input ----------
func _input(event):
	if not is_open:
		return
	# Abaikan klik mouse hasil salinan sentuhan, yang dipakai sentuhan aslinya
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_on_drag(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventMouseMotion:
		if mouse_down:
			_set_view(zoom, content.position + event.relative)

func _on_touch(e: InputEventScreenTouch):
	if e.pressed:
		if touches.is_empty():
			gesture_max = 0
			gesture_moved = false
			press_pos = e.position
			press_time = Time.get_ticks_msec() / 1000.0
			if view_tween:
				view_tween.kill()
		touches[e.index] = e.position
		gesture_max = maxi(gesture_max, touches.size())
		if touches.size() == 1:
			last_center = e.position
		elif touches.size() == 2:
			var pts = touches.values()
			last_center = (pts[0] + pts[1]) / 2.0
			last_dist = pts[0].distance_to(pts[1])
	else:
		if not touches.has(e.index):
			return
		touches.erase(e.index)
		if touches.size() == 1:
			last_center = touches.values()[0]
		elif touches.is_empty():
			_end_gesture(e.position)

func _on_drag(e: InputEventScreenDrag):
	if not touches.has(e.index):
		return
	touches[e.index] = e.position
	if touches.size() == 1:
		if e.position.distance_to(press_pos) > 20.0:
			gesture_moved = true
		var delta = e.position - last_center
		last_center = e.position
		_set_view(zoom, content.position + delta)
	elif touches.size() >= 2:
		var pts = touches.values()
		var c = (pts[0] + pts[1]) / 2.0
		var d = pts[0].distance_to(pts[1])
		if last_dist > 10.0:
			var nz = clampf(zoom * d / last_dist, 1.0, MAX_ZOOM)
			var q = (last_center - content.position) / zoom
			_set_view(nz, c - q * nz)
		last_dist = d
		last_center = c

# Ketuk 2x untuk zoom
func _end_gesture(pos: Vector2):
	var now = Time.get_ticks_msec() / 1000.0
	if now - open_time < 0.35:
		return
	var is_tap = gesture_max == 1 and not gesture_moved and now - press_time < 0.3
	if not is_tap:
		return
	if now - last_tap_time < 0.35 and pos.distance_to(last_tap_pos) < 80.0:
		last_tap_time = -10.0
		_toggle_zoom(pos)
	else:
		last_tap_time = now
		last_tap_pos = pos

# Mouse (untuk uji coba di PC)
func _on_mouse_button(e: InputEventMouseButton):
	if e.button_index == MOUSE_BUTTON_LEFT:
		mouse_down = e.pressed
	elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
		_zoom_at(e.position, clampf(zoom * 1.15, 1.0, MAX_ZOOM))
	elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_zoom_at(e.position, clampf(zoom / 1.15, 1.0, MAX_ZOOM))

# ---------- Pembuat UI ----------
func _lbl(txt: String, size: int, color: Color) -> Label:
	var l = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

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
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var bg = ColorRect.new()
	bg.color = Color("#262626")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(bg)

	view = Control.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.clip_contents = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(view)

	content = Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(content)

	tex_rect = TextureRect.new()
	tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(tex_rect)

	pin = DenahPin.new()
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(pin)

	# Bar atas: nama ruangan + tombol X
	var top = HBoxContainer.new()
	top.anchor_left = 0.0
	top.anchor_right = 1.0
	top.offset_left = 40.0
	top.offset_right = -40.0
	top.offset_top = 70.0
	top.offset_bottom = 150.0
	top.add_theme_constant_override("separation", 20)
	root.add_child(top)

	var chip = PanelContainer.new()
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", _box(Color.WHITE, 40, 32, 18))
	top.add_child(chip)
	title_lbl = _lbl("", 30, Color("#222222"))
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip.add_child(title_lbl)

	var x = Button.new()
	x.text = "X"
	x.custom_minimum_size = Vector2(80, 80)
	x.add_theme_font_size_override("font_size", 30)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		x.add_theme_color_override(c, Color("#333333"))
	var xs = _box(Color.WHITE, 40, 0, 0)
	for s in ["normal", "hover", "pressed", "focus"]:
		x.add_theme_stylebox_override(s, xs)
	x.pressed.connect(close)
	top.add_child(x)

	# Petunjuk gerakan di bawah (hilang sendiri)
	hint_chip = PanelContainer.new()
	hint_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_chip.anchor_left = 0.5
	hint_chip.anchor_right = 0.5
	hint_chip.anchor_top = 1.0
	hint_chip.anchor_bottom = 1.0
	hint_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_chip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint_chip.offset_top = -150.0
	hint_chip.offset_bottom = -150.0
	hint_chip.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.7), 40, 36, 18))
	var hl = _lbl("Cubit untuk zoom  •  Ketuk 2x untuk perbesar", 26, Color.WHITE)
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_chip.add_child(hl)
	root.add_child(hint_chip)
