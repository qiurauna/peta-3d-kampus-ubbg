extends CanvasLayer

const PEEK := 60.0
const GAP := 20
const ORANGE := Color("#E8601C")
const TAP_MOVE := 16.0

var sheet: PanelContainer
var badge_label: Label
var title_label: Label
var desc_label: Label
var photo_area: Control
var clip: Control
var image_row: HBoxContainer
var overlay: Control
var dots_row: HBoxContainer
var counter_pill: PanelContainer
var counter_label: Label
var viewer: Node = null

var photo_count: int = 0
var page_w: float = 0.0
var current_page: int = -1
var tween: Tween
var snap_tween: Tween
var closing: bool = false

# Foto ruangan yang sedang tampil (untuk dibuka layar penuh saat diketuk)
var photo_textures: Array = []

# Denah lantai (halaman terakhir di carousel)
var denah_tex: Texture2D = null
var denah_pos: Vector2 = Vector2(-1, -1)
var denah_page: int = -1

# Untuk tarik naik-turun panel
var dragging: bool = false
var drag_start_mouse: float = 0.0
var drag_start_y: float = 0.0
var drag_vel: float = 0.0
var expanded_y: float = 0.0
var collapsed_y: float = 0.0

# Untuk geser foto (carousel) dan ketukan
var car_dragging: bool = false
var car_pressing: bool = false
var car_moved: bool = false
var car_start_pos: Vector2 = Vector2.ZERO
var car_start_x: float = 0.0
var car_start_row_x: float = 0.0
var car_last_x: float = 0.0
var car_last_t: float = 0.0
var car_vel: float = 0.0

func _ready():
	layer = 6
	# Sembunyikan node lama di scene (kalau ada)
	for c in get_children():
		if c is CanvasItem:
			c.visible = false
	add_to_group("blocks_camera")
	_build_ui()
	sheet.visible = false
	set_process(false)
	# Penampil layar penuh untuk foto dan denah (dibuat otomatis, tidak perlu Autoload)
	viewer = DenahViewer.new()
	get_tree().root.add_child.call_deferred(viewer)

# Dipanggil kamera: sentuhan di atas panel tidak memutar peta
func blocks_point(pos: Vector2) -> bool:
	return sheet.visible and sheet.get_global_rect().has_point(pos)

func is_open() -> bool:
	return sheet.visible and not closing

func show_info(title: String, description: String, photos: Array = [], floor_number: int = 0):
	if tween:
		tween.kill()
	dragging = false
	closing = false
	title_label.text = title
	desc_label.text = description
	desc_label.visible = description.strip_edges() != ""
	if floor_number > 0:
		badge_label.text = "Lantai %d • Gedung A" % floor_number
	else:
		badge_label.text = "Gedung A"
	_load_photos(photos, floor_number, title)
	sheet.offset_top = 0.0
	sheet.offset_bottom = 0.0
	sheet.modulate.a = 0.0
	sheet.visible = true
	set_process(true)
	await get_tree().process_frame
	if not sheet.visible:
		return
	expanded_y = sheet.position.y
	var collapsed_h = title_label.get_global_rect().end.y - sheet.global_position.y + 40.0
	collapsed_y = expanded_y + sheet.size.y - collapsed_h
	sheet.position.y = expanded_y + 400.0
	tween = create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(sheet, "modulate:a", 1.0, 0.25)
	tween.tween_property(sheet, "position:y", expanded_y, 0.3)

func hide_info():
	if not sheet.visible:
		return
	dragging = false
	closing = true
	if tween:
		tween.kill()
	tween = create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(sheet, "modulate:a", 0.0, 0.2)
	tween.tween_property(sheet, "position:y", sheet.position.y + 400.0, 0.2)
	tween.chain().tween_callback(_on_hidden)

func _on_hidden():
	sheet.visible = false
	set_process(false)
	_clear_photos()

func _clear_photos():
	if snap_tween:
		snap_tween.kill()
	car_dragging = false
	car_pressing = false
	image_row.position.x = 0.0
	for c in image_row.get_children():
		image_row.remove_child(c)
		c.queue_free()
	for c in dots_row.get_children():
		dots_row.remove_child(c)
		c.queue_free()
	photo_count = 0
	photo_textures = []
	denah_tex = null
	denah_page = -1

func _load_photos(photos: Array, floor_number: int, title: String):
	_clear_photos()
	current_page = -1
	var textures: Array = []
	for p in photos:
		var path = str(p)
		if path == "" or not ResourceLoader.exists(path):
			continue
		var tex = load(path)
		if tex is Texture2D:
			textures.append(tex)
	photo_textures = textures

	# Denah lantai = halaman terakhir, hanya kalau ruangan ini punya titik di denah
	var dp: Vector2 = DenahData.find_pos(floor_number, title)
	if dp.x >= 0.0:
		var dpath: String = DenahData.image_path(floor_number)
		if dpath != "":
			var dt = load(dpath)
			if dt is Texture2D:
				denah_tex = dt
				denah_pos = dp

	photo_count = textures.size()
	if denah_tex != null:
		photo_count += 1
		denah_page = photo_count - 1
	photo_area.visible = photo_count > 0
	if photo_count == 0:
		return
	var vw = get_viewport().get_visible_rect().size.x
	var content_w = vw - 80.0
	page_w = content_w if photo_count == 1 else content_w - PEEK
	var photo_h = page_w * 0.75
	photo_area.custom_minimum_size = Vector2(0, photo_h)
	overlay.size = Vector2(page_w, photo_h)
	for tex in textures:
		var frame = PanelContainer.new()
		frame.custom_minimum_size = Vector2(page_w, photo_h)
		frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		frame.mouse_filter = Control.MOUSE_FILTER_PASS
		frame.add_theme_stylebox_override("panel", _box(Color.WHITE, 36, 0, 0))
		@warning_ignore("shadowed_variable_base_class")
		var tr = TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_PASS
		frame.add_child(tr)
		# Petunjuk kecil bahwa foto bisa diketuk (hapus 3 baris ini kalau tidak mau)
		var hint_layer = Control.new()
		hint_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(hint_layer)
		hint_layer.add_child(_make_zoom_hint())
		image_row.add_child(frame)
	if denah_tex != null:
		image_row.add_child(_make_denah_frame(denah_tex, denah_pos, photo_h))
	if photo_count > 1:
		for i in photo_count:
			var d = Panel.new()
			d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			d.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dots_row.add_child(d)
	counter_pill.visible = photo_count > 1
	dots_row.visible = photo_count > 1
	image_row.position.x = 0.0
	_set_page(0)

# Label kecil "Ketuk untuk memperbesar" di pojok kiri atas foto
func _make_zoom_hint() -> Control:
	var hint = PanelContainer.new()
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.55), 20, 16, 6))
	var hl = _lbl("Ketuk untuk memperbesar", 20, Color.WHITE)
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_child(hl)
	hint.position = Vector2(28, 24)
	return hint

# Halaman denah: gambar denah lengkap + pin di ruangan yang dipilih
func _make_denah_frame(tex: Texture2D, pos: Vector2, photo_h: float) -> Control:
	var frame = PanelContainer.new()
	frame.custom_minimum_size = Vector2(page_w, photo_h)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_theme_stylebox_override("panel", _box(Color.WHITE, 36, 0, 0))
	@warning_ignore("shadowed_variable_base_class")
	var tr = TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_child(tr)
	var dlayer = Control.new()
	dlayer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(dlayer)
	var pin = DenahPin.new()
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Posisi dihitung dari kanvas denah 1024 x 768
	pin.position = pos * (page_w / 1024.0) - Vector2(0, pin.lift)
	dlayer.add_child(pin)
	dlayer.add_child(_make_zoom_hint())
	return frame

func _open_denah():
	if denah_tex == null or viewer == null or not is_instance_valid(viewer):
		return
	viewer.open(denah_tex, denah_pos, title_label.text)

# Foto biasa dibuka layar penuh tanpa pin
func _open_photo(index: int):
	if index < 0 or index >= photo_textures.size():
		return
	if viewer == null or not is_instance_valid(viewer):
		return
	viewer.open(photo_textures[index], Vector2(-1, -1), title_label.text)

func _set_page(p: int):
	current_page = p
	counter_label.text = "%d/%d" % [p + 1, photo_count]
	var i = 0
	for d in dots_row.get_children():
		var active = (i == p)
		d.custom_minimum_size = Vector2(36 if active else 14, 14)
		d.add_theme_stylebox_override("panel", _box(ORANGE if active else Color(1, 1, 1, 0.75), 7, 0, 0))
		i += 1

func _process(_delta):
	if photo_count > 1:
		var p = clampi(roundi(-image_row.position.x / (page_w + GAP)), 0, photo_count - 1)
		if p != current_page:
			_set_page(p)

# ---------- Geser foto: 1 geseran = 1 foto, ketuk foto atau denah = buka layar penuh ----------
func _on_car_input(event):
	if photo_count < 1:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			car_pressing = true
			car_moved = false
			car_start_pos = event.position
			if photo_count > 1:
				car_dragging = true
				if snap_tween:
					snap_tween.kill()
				car_start_x = event.position.x
				car_start_row_x = image_row.position.x
				car_last_x = event.position.x
				car_last_t = Time.get_ticks_msec() / 1000.0
				car_vel = 0.0
		elif car_pressing:
			car_pressing = false
			var was_dragging = car_dragging
			car_dragging = false
			if was_dragging:
				_car_release(event.position.x)
			if not car_moved:
				if denah_tex != null and current_page == denah_page:
					_open_denah()
				elif current_page >= 0 and current_page < photo_textures.size():
					_open_photo(current_page)
	elif event is InputEventMouseMotion and car_pressing:
		if event.position.distance_to(car_start_pos) > TAP_MOVE:
			car_moved = true
		if car_dragging:
			var now = Time.get_ticks_msec() / 1000.0
			var dt = max(now - car_last_t, 0.001)
			car_vel = lerp(car_vel, (event.position.x - car_last_x) / dt, 0.4)
			car_last_x = event.position.x
			car_last_t = now
			var min_x = -(photo_count - 1) * (page_w + GAP)
			var x = car_start_row_x + (event.position.x - car_start_x)
			# Tidak ada gerakan melewati foto pertama atau terakhir
			x = clampf(x, min_x, 0.0)
			image_row.position.x = x

func _car_release(end_x: float):
	var stride = page_w + GAP
	var dx = end_x - car_start_x
	var vel = car_vel
	if Time.get_ticks_msec() / 1000.0 - car_last_t > 0.08:
		vel = 0.0
	var start_page = clampi(roundi(-car_start_row_x / stride), 0, photo_count - 1)
	var target = start_page
	if dx < -page_w * 0.2 or vel < -600.0:
		target += 1
	elif dx > page_w * 0.2 or vel > 600.0:
		target -= 1
	target = clampi(target, 0, photo_count - 1)
	if snap_tween:
		snap_tween.kill()
	snap_tween = create_tween()
	snap_tween.set_trans(Tween.TRANS_CUBIC)
	snap_tween.set_ease(Tween.EASE_OUT)
	snap_tween.tween_property(image_row, "position:x", -target * stride, 0.3)

# ---------- Tarik panel naik-turun ----------
func _on_drag_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			if tween:
				tween.kill()
			drag_start_mouse = get_viewport().get_mouse_position().y
			drag_start_y = sheet.position.y
			drag_vel = 0.0
		elif dragging:
			dragging = false
			_release_drag()
	elif event is InputEventMouseMotion and dragging:
		var my = get_viewport().get_mouse_position().y
		var ny = drag_start_y + (my - drag_start_mouse)
		sheet.position.y = clamp(ny, expanded_y - 30.0, collapsed_y + 40.0)
		drag_vel = lerp(drag_vel, event.relative.y, 0.5)

func _release_drag():
	var cur = sheet.position.y
	var projected = cur + drag_vel * 8.0
	var has_mid = collapsed_y - expanded_y > 100.0
	var target = expanded_y
	if has_mid and abs(projected - collapsed_y) < abs(projected - expanded_y):
		target = collapsed_y
	if tween:
		tween.kill()
	tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(sheet, "position:y", target, 0.25)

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
	sheet = PanelContainer.new()
	sheet.anchor_left = 0.0
	sheet.anchor_right = 1.0
	sheet.anchor_top = 1.0
	sheet.anchor_bottom = 1.0
	sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var sbs = _box(Color("#FBF6EE"), 0, 40, 10)
	sbs.corner_radius_top_left = 56
	sbs.corner_radius_top_right = 56
	sbs.content_margin_bottom = 60
	sheet.add_theme_stylebox_override("panel", sbs)
	add_child(sheet)

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 24)
	sheet.add_child(vb)

	# Area tarik + garis kecil (drag handle)
	var drag_zone = Control.new()
	drag_zone.custom_minimum_size = Vector2(0, 56)
	drag_zone.mouse_filter = Control.MOUSE_FILTER_STOP
	drag_zone.gui_input.connect(_on_drag_input)
	vb.add_child(drag_zone)
	var handle = Panel.new()
	handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	handle.anchor_left = 0.5
	handle.anchor_right = 0.5
	handle.offset_left = -45.0
	handle.offset_right = 45.0
	handle.offset_top = 14.0
	handle.offset_bottom = 22.0
	handle.add_theme_stylebox_override("panel", _box(Color("#D0D0D0"), 4, 0, 0))
	drag_zone.add_child(handle)

	# Baris atas: badge + tombol X
	var top = HBoxContainer.new()
	vb.add_child(top)
	var badge = PanelContainer.new()
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _box(Color("#FFE3CF"), 30, 22, 10))
	top.add_child(badge)
	var bh = HBoxContainer.new()
	bh.add_theme_constant_override("separation", 12)
	badge.add_child(bh)
	var dot = Panel.new()
	dot.custom_minimum_size = Vector2(16, 16)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", _box(ORANGE, 8, 0, 0))
	bh.add_child(dot)
	badge_label = _lbl("Lantai 1 • Gedung A", 26, Color("#B5501A"))
	bh.add_child(badge_label)
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var x = Button.new()
	x.text = "X"
	x.custom_minimum_size = Vector2(80, 80)
	x.add_theme_font_size_override("font_size", 30)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		x.add_theme_color_override(c, Color("#444444"))
	var xs = _box(Color("#E6E3DF"), 40, 0, 0)
	for s in ["normal", "hover", "pressed", "focus"]:
		x.add_theme_stylebox_override(s, xs)
	x.pressed.connect(hide_info)
	top.add_child(x)

	# Judul (juga bisa dipakai untuk menarik panel)
	title_label = _lbl("", 42, Color("#222222"))
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.mouse_filter = Control.MOUSE_FILTER_STOP
	title_label.gui_input.connect(_on_drag_input)
	vb.add_child(title_label)

	# Carousel foto (digeser lewat kode sendiri, bukan ScrollContainer)
	photo_area = Control.new()
	vb.add_child(photo_area)
	clip = Control.new()
	clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_STOP
	clip.gui_input.connect(_on_car_input)
	photo_area.add_child(clip)
	image_row = HBoxContainer.new()
	image_row.mouse_filter = Control.MOUSE_FILTER_PASS
	image_row.add_theme_constant_override("separation", GAP)
	clip.add_child(image_row)

	# Titik halaman dan teks 1/3 di atas foto
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo_area.add_child(overlay)
	dots_row = HBoxContainer.new()
	dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dots_row.add_theme_constant_override("separation", 8)
	dots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots_row.anchor_left = 0.0
	dots_row.anchor_right = 1.0
	dots_row.anchor_top = 1.0
	dots_row.anchor_bottom = 1.0
	dots_row.offset_top = -44.0
	dots_row.offset_bottom = -20.0
	overlay.add_child(dots_row)
	counter_pill = PanelContainer.new()
	counter_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counter_pill.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.45), 20, 18, 6))
	counter_pill.anchor_left = 1.0
	counter_pill.anchor_right = 1.0
	counter_pill.anchor_top = 1.0
	counter_pill.anchor_bottom = 1.0
	counter_pill.offset_left = -24.0
	counter_pill.offset_right = -24.0
	counter_pill.offset_top = -24.0
	counter_pill.offset_bottom = -24.0
	counter_pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	counter_pill.grow_vertical = Control.GROW_DIRECTION_BEGIN
	overlay.add_child(counter_pill)
	counter_label = _lbl("1/1", 24, Color.WHITE)
	counter_pill.add_child(counter_label)

	# Deskripsi
	desc_label = _lbl("", 28, Color("#7A7A7A"))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(desc_label)
