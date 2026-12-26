extends CanvasLayer

# 1 = Lantai 1, 2, dan 3 ikut tampil. Ubah jadi 2 kalau mau Lantai 1 disembunyikan.
var min_floor: int = 1

var dim: ColorRect
var sheet: PanelContainer
var search_box: LineEdit
var list_scroll: ScrollContainer
var list_box: VBoxContainer
var tab_panels: Dictionary = {}
var tab_names: Dictionary = {}
var tab_badges: Dictionary = {}
var tab_counts: Dictionary = {}
var filter_floor: int = 0
var slide_tween: Tween
var list_tween: Tween

# Untuk membedakan ketukan dan geseran di daftar
var tap_start: Vector2 = Vector2.ZERO
var tap_scroll: int = 0

func _ready():
	layer = 10
	add_to_group("blocks_camera")
	_build_ui()
	visible = false

func blocks_point(_pos: Vector2) -> bool:
	return visible

func open():
	search_box.text = ""
	filter_floor = 0
	_refresh()
	visible = true
	if slide_tween:
		slide_tween.kill()
	dim.modulate.a = 0.0
	sheet.modulate.a = 0.0
	sheet.offset_top = 120.0
	sheet.offset_bottom = 120.0
	slide_tween = create_tween().set_parallel(true)
	slide_tween.set_trans(Tween.TRANS_CUBIC)
	slide_tween.set_ease(Tween.EASE_OUT)
	slide_tween.tween_property(dim, "modulate:a", 1.0, 0.25)
	slide_tween.tween_property(sheet, "modulate:a", 1.0, 0.25)
	slide_tween.tween_property(sheet, "offset_top", 0.0, 0.3)
	slide_tween.tween_property(sheet, "offset_bottom", 0.0, 0.3)

func close():
	search_box.release_focus()
	if slide_tween:
		slide_tween.kill()
	slide_tween = create_tween().set_parallel(true)
	slide_tween.set_trans(Tween.TRANS_CUBIC)
	slide_tween.set_ease(Tween.EASE_IN)
	slide_tween.tween_property(dim, "modulate:a", 0.0, 0.2)
	slide_tween.tween_property(sheet, "modulate:a", 0.0, 0.2)
	slide_tween.tween_property(sheet, "offset_top", 120.0, 0.2)
	slide_tween.tween_property(sheet, "offset_bottom", 120.0, 0.2)
	slide_tween.chain().tween_callback(func(): visible = false)

func _get_markers() -> Array:
	var res: Array = []
	for m in get_tree().get_nodes_in_group("markers"):
		if m.get_floor_number() >= min_floor:
			res.append(m)
	res.sort_custom(func(a, b):
		if a.get_floor_number() != b.get_floor_number():
			return a.get_floor_number() < b.get_floor_number()
		return a.room_title < b.room_title)
	return res

func _refresh():
	for c in list_box.get_children():
		list_box.remove_child(c)
		c.queue_free()
	var query = search_box.text.strip_edges().to_lower()
	var counts = {0: 0, 1: 0, 2: 0, 3: 0}
	var shown = 0
	for m in _get_markers():
		var f = m.get_floor_number()
		counts[0] += 1
		counts[f] += 1
		if filter_floor != 0 and f != filter_floor:
			continue
		if query != "" and not m.room_title.to_lower().contains(query):
			continue
		_add_row(m)
		shown += 1
	if shown == 0:
		list_box.add_child(_lbl("Ruangan tidak ditemukan", 30, Color("#9E9E9E")))
	for k in tab_counts:
		tab_counts[k].text = str(counts[k])
	_style_tabs()
	# Animasi fade daftar
	if list_tween:
		list_tween.kill()
	list_scroll.modulate.a = 0.0
	list_tween = create_tween()
	list_tween.tween_property(list_scroll, "modulate:a", 1.0, 0.15)

func _style_tabs():
	for k in tab_panels:
		var active = (k == filter_floor)
		tab_panels[k].add_theme_stylebox_override("panel", _pill(Color("#E8601C") if active else Color("#F0EEEA"), 40, 26, 12))
		tab_names[k].add_theme_color_override("font_color", Color.WHITE if active else Color("#444444"))
		tab_badges[k].add_theme_stylebox_override("panel", _pill(Color("#F4A07A") if active else Color.WHITE, 30, 14, 4))
		tab_counts[k].add_theme_color_override("font_color", Color.WHITE if active else Color("#666666"))

func _add_row(m):
	var f = m.get_floor_number()
	# Baris biasa (bukan Button) supaya geseran jari sampai ke daftar
	var b = Control.new()
	b.custom_minimum_size = Vector2(0, 110)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.gui_input.connect(_on_row_input.bind(b, m))
	var row = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var t = _lbl(m.room_title, 32, Color("#222222"))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.clip_text = true
	row.add_child(t)
	var badge = PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var colors = {1: "#FFE0D0", 2: "#D5EEF0", 3: "#E4DDF7"}
	var sb = _pill(Color(colors[f]), 20, 18, 8)
	badge.add_theme_stylebox_override("panel", sb)
	badge.add_child(_lbl("Lantai " + str(f), 26, Color("#444444")))
	row.add_child(badge)
	list_box.add_child(b)
	# Garis tipis di bawah tiap ruangan
	var line = ColorRect.new()
	line.color = Color("#E6E3DF")
	line.custom_minimum_size = Vector2(0, 3)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list_box.add_child(line)

# Ruangan hanya terpilih kalau jari tidak bergeser (ketukan murni)
func _on_row_input(event, row, m):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			tap_start = event.global_position
			tap_scroll = list_scroll.scroll_vertical
			row.modulate = Color(0.85, 0.85, 0.85)
		else:
			row.modulate = Color.WHITE
			var moved = event.global_position.distance_to(tap_start)
			var scrolled = abs(list_scroll.scroll_vertical - tap_scroll)
			if moved < 24.0 and scrolled < 12:
				_on_pick(m)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		if event.global_position.distance_to(tap_start) >= 24.0:
			row.modulate = Color.WHITE

func _on_pick(m):
	close()
	get_tree().call_group("floor_manager", "switch_floor", m.get_floor_number())
	await get_tree().create_timer(0.4).timeout
	var rig = get_tree().current_scene.get_node_or_null("CameraRig")
	if rig and rig.has_method("focus_point"):
		rig.focus_point(m.global_position)
	m._trigger_click()

func _on_dim_input(event):
	if event is InputEventMouseButton and event.pressed:
		close()

func _on_tab(floor_number: int):
	filter_floor = floor_number
	_refresh()

func _lbl(txt: String, size: int, color: Color) -> Label:
	var l = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _pill(color: Color, radius: int, mx: int, my: int) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = mx
	sb.content_margin_right = mx
	sb.content_margin_top = my
	sb.content_margin_bottom = my
	return sb

func _build_tab(f: int) -> Control:
	var tab = PanelContainer.new()
	tab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.add_child(hb)
	var nm = _lbl("Semua" if f == 0 else "Lantai " + str(f), 28, Color("#444444"))
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(nm)
	var badge = PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(badge)
	var cnt = _lbl("0", 24, Color("#666666"))
	badge.add_child(cnt)
	# Tombol transparan di atas tab untuk menerima ketukan
	var btn = Button.new()
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	btn.pressed.connect(_on_tab.bind(f))
	tab.add_child(btn)
	tab_panels[f] = tab
	tab_names[f] = nm
	tab_badges[f] = badge
	tab_counts[f] = cnt
	return tab

func _build_ui():
	dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	sheet = PanelContainer.new()
	sheet.anchor_left = 0.0
	sheet.anchor_right = 1.0
	sheet.anchor_top = 0.15
	sheet.anchor_bottom = 1.0
	var sbs = _pill(Color.WHITE, 0, 40, 40)
	sbs.corner_radius_top_left = 48
	sbs.corner_radius_top_right = 48
	sheet.add_theme_stylebox_override("panel", sbs)
	add_child(sheet)

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 24)
	sheet.add_child(vb)

	# Header
	var head = HBoxContainer.new()
	head.custom_minimum_size = Vector2(0, 80)
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(80, 0)
	head.add_child(spacer)
	var title = _lbl("Cari Ruangan", 40, Color("#222222"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(title)
	var x = Button.new()
	x.text = "X"
	x.flat = true
	x.custom_minimum_size = Vector2(80, 0)
	x.add_theme_font_size_override("font_size", 40)
	x.add_theme_color_override("font_color", Color("#222222"))
	x.add_theme_color_override("font_hover_color", Color("#222222"))
	x.add_theme_color_override("font_pressed_color", Color("#222222"))
	x.pressed.connect(close)
	head.add_child(x)
	vb.add_child(head)

	# Kolom cari
	search_box = LineEdit.new()
	search_box.placeholder_text = "Cari ruangan..."
	search_box.custom_minimum_size = Vector2(0, 100)
	search_box.add_theme_font_size_override("font_size", 32)
	search_box.add_theme_color_override("font_color", Color("#222222"))
	search_box.add_theme_color_override("font_placeholder_color", Color("#9E9E9E"))
	search_box.add_theme_color_override("caret_color", Color("#222222"))
	var sbox = _pill(Color("#F2F2F2"), 30, 30, 10)
	search_box.add_theme_stylebox_override("normal", sbox)
	search_box.add_theme_stylebox_override("focus", sbox)
	search_box.text_changed.connect(func(_t): _refresh())
	vb.add_child(search_box)

	# Tab (bisa digeser ke samping kalau tidak muat)
	var tab_scroll = ScrollContainer.new()
	tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(tab_scroll)
	var tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 16)
	tab_scroll.add_child(tabs)
	var floor_list = [0]
	for f in range(min_floor, 4):
		floor_list.append(f)
	for f in floor_list:
		tabs.add_child(_build_tab(f))

	vb.add_child(_lbl("Daftar Ruangan", 26, Color("#9E9E9E")))

	# Daftar hasil
	list_scroll = ScrollContainer.new()
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.scroll_deadzone = 20
	vb.add_child(list_scroll)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 0)
	list_scroll.add_child(list_box)
