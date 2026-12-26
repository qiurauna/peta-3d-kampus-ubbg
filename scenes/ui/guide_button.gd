extends CanvasLayer

const ORANGE := Color("#E8601C")
const SOFT := Color("#FFE3CF")
const GAP := 40
const PAGE_H := 600.0   # tinggi area isi panduan, naikkan kalau ada teks terpotong

const PAGE_TITLES := ["Menggerakkan Kamera", "Fitur Aplikasi"]

# Isi panduan: [judul, penjelasan, jenis ikon]
var PAGE_DATA = [
	[
		["Putar bangunan", "Geser 1 jari ke segala arah untuk melihat bangunan dari sisi lain.", 0],
		["Geser posisi", "Geser 2 jari bersamaan untuk menggeser peta ke arah yang diinginkan.", 1],
		["Zoom", "Jauhkan atau dekatkan 2 jari untuk memperbesar dan memperkecil.", 2],
		["Kembali ke awal", "Ketuk tombol rumah untuk mengembalikan tampilan ke posisi semula.", 3],
	],
	[
		["Ganti lantai", "Ketuk tombol +, lalu pilih lantai 1, 2, atau 3. Satu lantai tampil sekaligus.", 4],
		["Cari ruangan", "Ketuk ikon kaca pembesar, ketik nama ruangan, lalu pilih hasilnya.", 5],
		["Info ruangan", "Ketuk pin untuk melihat foto dan detail. Geser foto ke samping.", 6],
		["Tombol Label", "Nyalakan untuk menampilkan nama semua pin, matikan agar peta bersih.", 7],
	],
]

# ---------- Ikon "?" untuk tombol ----------
class QMark extends Control:
	func _draw():
		var c = size / 2.0
		draw_circle(c, min(size.x, size.y) * 0.46, Color("#333333"))
		var f = ThemeDB.fallback_font
		var fs = 34
		var ts = f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var asc = f.get_ascent(fs)
		draw_string(f, Vector2(c.x - ts.x / 2.0, c.y - ts.y / 2.0 + asc), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)

# ---------- Ikon panduan digambar lewat kode ----------
# 0 putar, 1 geser, 2 zoom, 3 rumah, 4 lantai, 5 cari, 6 pin, 7 label
class GuideIcon extends Control:
	var kind: int = 0
	var col: Color = Color("#E8601C")
	var soft: Color = Color("#FFE3CF")

	func _arrow(a: Vector2, b: Vector2, w: float, head: float):
		var d = (b - a).normalized()
		var n = Vector2(-d.y, d.x)
		draw_line(a, b - d * head * 0.5, col, w, true)
		draw_colored_polygon(PackedVector2Array([
			b, b - d * head + n * head * 0.6, b - d * head - n * head * 0.6]), col)

	func _draw():
		var ctr = size / 2.0
		var r = min(size.x, size.y) * 0.34
		match kind:
			0:
				var a_end = deg_to_rad(210.0)
				draw_arc(ctr, r, deg_to_rad(-60.0), a_end, 40, col, 6.0, true)
				var p = ctr + Vector2(cos(a_end), sin(a_end)) * r
				var t = Vector2(-sin(a_end), cos(a_end))
				var n = Vector2(cos(a_end), sin(a_end))
				var hl = 22.0
				draw_colored_polygon(PackedVector2Array([
					p + t * hl * 0.7,
					p - t * hl * 0.3 + n * hl * 0.6,
					p - t * hl * 0.3 - n * hl * 0.6]), col)
			1:
				for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					_arrow(ctr + d * r * 0.3, ctr + d * r * 1.15, 6.0, 18.0)
				draw_circle(ctr, r * 0.16, col)
			2:
				for d in [Vector2(1, -1).normalized(), Vector2(-1, 1).normalized()]:
					_arrow(ctr + d * r * 0.25, ctr + d * r * 1.15, 6.0, 18.0)
			3:
				var s = size
				var cx = s.x / 2.0
				draw_colored_polygon(PackedVector2Array([
					Vector2(cx, s.y * 0.22),
					Vector2(s.x * 0.8, s.y * 0.5),
					Vector2(s.x * 0.2, s.y * 0.5)]), col)
				draw_rect(Rect2(s.x * 0.31, s.y * 0.5, s.x * 0.38, s.y * 0.26), col)
				draw_rect(Rect2(s.x * 0.45, s.y * 0.6, s.x * 0.1, s.y * 0.16), soft)
			4:
				var w = r * 1.15
				var h = r * 0.55
				var cy = ctr.y - r * 0.55
				draw_colored_polygon(PackedVector2Array([
					Vector2(ctr.x, cy - h), Vector2(ctr.x + w, cy),
					Vector2(ctr.x, cy + h), Vector2(ctr.x - w, cy)]), col)
				for i in 2:
					var y = cy + r * 0.5 * (i + 1)
					draw_polyline(PackedVector2Array([
						Vector2(ctr.x - w, y), Vector2(ctr.x, y + h), Vector2(ctr.x + w, y)]), col, 6.0, true)
			5:
				var cc = ctr + Vector2(-r * 0.15, -r * 0.15)
				var rr = r * 0.72
				draw_arc(cc, rr, 0.0, TAU, 40, col, 6.0, true)
				var dir = Vector2(1, 1).normalized()
				draw_line(cc + dir * rr, cc + dir * (rr + r * 0.65), col, 9.0, true)
			6:
				var hc = ctr + Vector2(0, -r * 0.3)
				var hr = r * 0.62
				draw_circle(hc, hr, col)
				draw_colored_polygon(PackedVector2Array([
					hc + Vector2(-hr * 0.82, hr * 0.55),
					ctr + Vector2(0, r * 1.05),
					hc + Vector2(hr * 0.82, hr * 0.55)]), col)
				draw_circle(hc, hr * 0.38, soft)
			7:
				var sb = StyleBoxFlat.new()
				sb.bg_color = col
				sb.set_corner_radius_all(40)
				var pw = r * 2.1
				var ph = r * 1.1
				draw_style_box(sb, Rect2(ctr.x - pw / 2.0, ctr.y - ph / 2.0, pw, ph))
				draw_circle(Vector2(ctr.x + pw / 2.0 - ph / 2.0, ctr.y), ph * 0.36, Color.WHITE)

var fab: PanelContainer
var popup: Control
var dim: ColorRect
var sheet: PanelContainer
var page_title: Label
var clip: Control
var page_row: HBoxContainer
var dots_row: HBoxContainer
var next_btn: Button
var pages: Array = []
var bold_font: FontVariation

var page_w: float = 0.0
var current_page: int = 0
var is_open: bool = false
var revealed: bool = false
var tween: Tween
var fab_tween: Tween
var snap_tween: Tween
var title_tween: Tween

# Geser halaman
var car_dragging: bool = false
var car_start_x: float = 0.0
var car_start_row_x: float = 0.0
var car_last_x: float = 0.0
var car_last_t: float = 0.0
var car_vel: float = 0.0

func _ready():
	layer = 8
	add_to_group("blocks_camera")
	bold_font = FontVariation.new()
	bold_font.base_font = ThemeDB.fallback_font
	bold_font.variation_embolden = 0.6
	_build_ui()
	popup.visible = false
	visible = false

# Dipanggil kamera: sentuhan di atas tombol/pop up tidak menggerakkan peta
func blocks_point(pos: Vector2) -> bool:
	return visible and (popup.visible or fab.get_global_rect().has_point(pos))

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
	fab.modulate.a = 0.0
	visible = true
	var tw = create_tween()
	tw.tween_interval(0.3)
	tw.tween_property(fab, "modulate:a", 1.0, 0.4)

func _on_fab_pressed():
	fab.pivot_offset = fab.size / 2.0
	if fab_tween:
		fab_tween.kill()
	fab.scale = Vector2(0.88, 0.88)
	fab_tween = create_tween()
	fab_tween.set_trans(Tween.TRANS_BACK)
	fab_tween.set_ease(Tween.EASE_OUT)
	fab_tween.tween_property(fab, "scale", Vector2.ONE, 0.3)
	open()

func _layout_pages():
	var vw = get_viewport().get_visible_rect().size.x
	page_w = vw - 80.0
	clip.custom_minimum_size = Vector2(0, PAGE_H)
	for p in pages:
		p["box"].custom_minimum_size = Vector2(page_w, 0)

func open():
	if is_open:
		return
	is_open = true
	if tween:
		tween.kill()
	if snap_tween:
		snap_tween.kill()
	car_dragging = false
	_layout_pages()
	page_row.position.x = 0.0
	page_title.text = PAGE_TITLES[0]
	page_title.modulate.a = 1.0
	_set_page(0)
	popup.visible = true
	dim.modulate.a = 0.0
	sheet.modulate.a = 0.0
	sheet.offset_top = 600.0
	sheet.offset_bottom = 600.0
	var items: Array = pages[0]["items"]
	for it in items:
		it.modulate.a = 0.0
	next_btn.modulate.a = 0.0
	tween = create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(dim, "modulate:a", 1.0, 0.25)
	tween.tween_property(sheet, "modulate:a", 1.0, 0.25)
	tween.tween_property(sheet, "offset_top", 0.0, 0.4)
	tween.tween_property(sheet, "offset_bottom", 0.0, 0.4)
	for i in items.size():
		tween.tween_property(items[i], "modulate:a", 1.0, 0.3).set_delay(0.15 + i * 0.08)
	tween.tween_property(next_btn, "modulate:a", 1.0, 0.3).set_delay(0.15 + items.size() * 0.08)

func close():
	if not is_open:
		return
	is_open = false
	car_dragging = false
	if tween:
		tween.kill()
	if snap_tween:
		snap_tween.kill()
	tween = create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(dim, "modulate:a", 0.0, 0.2)
	tween.tween_property(sheet, "modulate:a", 0.0, 0.2)
	tween.tween_property(sheet, "offset_top", 600.0, 0.25)
	tween.tween_property(sheet, "offset_bottom", 600.0, 0.25)
	tween.chain().tween_callback(func(): popup.visible = false)

func _on_dim_input(event):
	if event is InputEventMouseButton and event.pressed:
		close()

# ---------- Halaman ----------
func _set_title(txt: String):
	if page_title.text == txt:
		return
	if title_tween:
		title_tween.kill()
	title_tween = create_tween()
	title_tween.tween_property(page_title, "modulate:a", 0.0, 0.1)
	title_tween.tween_callback(func(): page_title.text = txt)
	title_tween.tween_property(page_title, "modulate:a", 1.0, 0.15)

func _set_page(p: int):
	current_page = p
	var i = 0
	for d in dots_row.get_children():
		var active = (i == p)
		d.custom_minimum_size = Vector2(40 if active else 14, 14)
		d.add_theme_stylebox_override("panel", _box(ORANGE if active else Color("#DDD5C8"), 7, 0, 0))
		i += 1
	next_btn.text = "Mengerti" if p == pages.size() - 1 else "Lanjut"
	_set_title(PAGE_TITLES[p])

func _go_to(p: int):
	p = clampi(p, 0, pages.size() - 1)
	_set_page(p)
	if snap_tween:
		snap_tween.kill()
	snap_tween = create_tween()
	snap_tween.set_trans(Tween.TRANS_CUBIC)
	snap_tween.set_ease(Tween.EASE_OUT)
	snap_tween.tween_property(page_row, "position:x", -p * (page_w + GAP), 0.35)

func _on_next():
	if current_page < pages.size() - 1:
		_go_to(current_page + 1)
	else:
		close()

# ---------- Geser halaman: 1 geseran = 1 halaman ----------
func _on_car_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			car_dragging = true
			if snap_tween:
				snap_tween.kill()
			car_start_x = event.position.x
			car_start_row_x = page_row.position.x
			car_last_x = event.position.x
			car_last_t = Time.get_ticks_msec() / 1000.0
			car_vel = 0.0
		elif car_dragging:
			car_dragging = false
			_car_release(event.position.x)
	elif event is InputEventMouseMotion and car_dragging:
		var now = Time.get_ticks_msec() / 1000.0
		var dt = max(now - car_last_t, 0.001)
		car_vel = lerp(car_vel, (event.position.x - car_last_x) / dt, 0.4)
		car_last_x = event.position.x
		car_last_t = now
		var min_x = -(pages.size() - 1) * (page_w + GAP)
		var x = car_start_row_x + (event.position.x - car_start_x)
		# Efek tarik karet di ujung
		if x > 0.0:
			x *= 0.35
		elif x < min_x:
			x = min_x + (x - min_x) * 0.35
		page_row.position.x = x

func _car_release(end_x: float):
	var stride = page_w + GAP
	var dx = end_x - car_start_x
	var vel = car_vel
	if Time.get_ticks_msec() / 1000.0 - car_last_t > 0.08:
		vel = 0.0
	var start_page = clampi(roundi(-car_start_row_x / stride), 0, pages.size() - 1)
	var target = start_page
	if dx < -page_w * 0.2 or vel < -600.0:
		target += 1
	elif dx > page_w * 0.2 or vel > 600.0:
		target -= 1
	_go_to(target)

# ---------- Pembuat UI ----------
func _lbl(txt: String, size: int, color: Color, bold: bool = false) -> Label:
	var l = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", bold_font)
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

func _make_row(title: String, desc: String, kind: int) -> Control:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var circle = PanelContainer.new()
	circle.custom_minimum_size = Vector2(108, 108)
	circle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	circle.add_theme_stylebox_override("panel", _box(SOFT, 54, 0, 0))
	var icon = GuideIcon.new()
	icon.kind = kind
	icon.custom_minimum_size = Vector2(108, 108)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	circle.add_child(icon)
	row.add_child(circle)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t = _lbl(title, 34, Color("#222222"), true)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t)
	var d = _lbl(desc, 26, Color("#6B6B6B"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(d)
	row.add_child(col)
	return row

func _build_ui():
	# ----- Tombol "?" di sisi kanan, di bawah tombol rumah -----
	fab = PanelContainer.new()
	fab.anchor_left = 1.0
	fab.anchor_right = 1.0
	fab.anchor_top = 0.0
	fab.anchor_bottom = 0.0
	fab.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fab.offset_left = -30.0
	fab.offset_right = -30.0
	fab.offset_top = 570.0
	fab.offset_bottom = 570.0
	var fsb = _box(Color.WHITE, 50, 24, 24)
	fsb.shadow_size = 6
	fsb.shadow_color = Color(0, 0, 0, 0.25)
	fab.add_theme_stylebox_override("panel", fsb)
	add_child(fab)
	var q = QMark.new()
	q.custom_minimum_size = Vector2(52, 52)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fab.add_child(q)
	var fbtn = Button.new()
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		fbtn.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	fbtn.pressed.connect(_on_fab_pressed)
	fab.add_child(fbtn)

	# ----- Pop up panduan -----
	popup = Control.new()
	popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(popup)

	dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	popup.add_child(dim)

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
	popup.add_child(sheet)

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 28)
	sheet.add_child(vb)

	# Garis kecil di atas
	var handle = Panel.new()
	handle.custom_minimum_size = Vector2(90, 8)
	handle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	handle.add_theme_stylebox_override("panel", _box(Color("#D0D0D0"), 4, 0, 0))
	vb.add_child(handle)

	# Badge + tombol X
	var top = HBoxContainer.new()
	vb.add_child(top)
	var badge = PanelContainer.new()
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _box(SOFT, 30, 22, 10))
	top.add_child(badge)
	var bh = HBoxContainer.new()
	bh.add_theme_constant_override("separation", 12)
	badge.add_child(bh)
	var dot = Panel.new()
	dot.custom_minimum_size = Vector2(16, 16)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", _box(ORANGE, 8, 0, 0))
	bh.add_child(dot)
	bh.add_child(_lbl("Panduan", 26, Color("#B5501A"), true))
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
	x.pressed.connect(close)
	top.add_child(x)

	# Judul halaman
	page_title = _lbl(PAGE_TITLES[0], 44, Color("#222222"), true)
	page_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(page_title)

	# Area halaman (digeser lewat kode)
	clip = Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_STOP
	clip.custom_minimum_size = Vector2(0, PAGE_H)
	clip.gui_input.connect(_on_car_input)
	vb.add_child(clip)
	page_row = HBoxContainer.new()
	page_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_row.add_theme_constant_override("separation", GAP)
	clip.add_child(page_row)
	for p in PAGE_DATA.size():
		var box = VBoxContainer.new()
		box.add_theme_constant_override("separation", 28)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page_row.add_child(box)
		var items: Array = []
		for d in PAGE_DATA[p]:
			var row = _make_row(d[0], d[1], d[2])
			box.add_child(row)
			items.append(row)
		pages.append({"box": box, "items": items})

	# Titik penanda halaman
	dots_row = HBoxContainer.new()
	dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dots_row.add_theme_constant_override("separation", 10)
	dots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(dots_row)
	for i in PAGE_DATA.size():
		var d = Panel.new()
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dots_row.add_child(d)

	# Tombol Lanjut / Mengerti
	next_btn = Button.new()
	next_btn.text = "Lanjut"
	next_btn.custom_minimum_size = Vector2(0, 100)
	next_btn.add_theme_font_size_override("font_size", 34)
	next_btn.add_theme_font_override("font", bold_font)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		next_btn.add_theme_color_override(c, Color.WHITE)
	var ok_n = _box(ORANGE, 50, 0, 0)
	var ok_p = _box(Color("#C94E12"), 50, 0, 0)
	next_btn.add_theme_stylebox_override("normal", ok_n)
	next_btn.add_theme_stylebox_override("hover", ok_n)
	next_btn.add_theme_stylebox_override("focus", ok_n)
	next_btn.add_theme_stylebox_override("pressed", ok_p)
	next_btn.pressed.connect(_on_next)
	vb.add_child(next_btn)
