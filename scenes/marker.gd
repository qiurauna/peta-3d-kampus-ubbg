extends Node3D
class_name Marker

@export var room_title: String = "Ruangan"
@export_multiline var room_description: String = ""
@export var room_image: Texture2D
@export var photo_paths: PackedStringArray = []

@onready var pin_mesh: Node3D = $PinMesh
@onready var label: Label3D = $Label3D
@onready var area: Area3D = $Area3D

# Warna pin saat dipilih
var highlight_color: Color = Color("#1FD65F")
var highlight_scale: float = 1.5

var base_y: float
var bob_speed: float = 1.8
var bob_height: float = 1.0
var time_offset: float
var capsule: PanelContainer
var cap_label: Label

var pin_mats: Array = []
var base_colors: Array = []
var is_highlighted: bool = false
var hl_tween: Tween
var label_alpha: float = 0.0
var press_pos: Vector2 = Vector2.ZERO
var pressing: bool = false
const TAP_MAX_MOVE := 24.0

# Dipakai bersama oleh semua pin
static var labels_on: bool = false
static var toggle_node: Node = null
static var hint_layer: CanvasLayer = null
static var hint_panel: PanelContainer = null
static var hint_tween: Tween = null
static var hint_dismissed: bool = false
# Waktu ketukan terakhir yang mengenai sebuah pin (dibaca kamera)
static var last_tap_msec: int = 0

func _ready():
	base_y = pin_mesh.position.y
	time_offset = randf() * TAU
	add_to_group("markers")
	label.text = room_title
	label.visible = false
	area.input_event.connect(_on_input_event)
	# Salin material tiap pin supaya warnanya tidak ikut berubah di pin lain
	for child in pin_mesh.get_children():
		if child is MeshInstance3D and child.material_override:
			var m = child.material_override.duplicate()
			m.no_depth_test = true
			m.emission_enabled = true
			m.emission = highlight_color
			m.emission_energy_multiplier = 0.0
			child.material_override = m
			pin_mats.append(m)
			base_colors.append(m.albedo_color)
	_build_capsule()
	_make_hint()
	_make_toggle()

func _process(delta):
	pin_mesh.position.y = base_y + sin(Time.get_ticks_msec() / 1000.0 * bob_speed + time_offset) * bob_height
	if capsule.visible:
		var cam = get_viewport().get_camera_3d()
		if cam.is_position_behind(area.global_position):
			capsule.modulate.a = 0.0
		else:
			capsule.modulate.a = 1.0
			var p = cam.unproject_position(area.global_position)
			capsule.position = p + Vector2(40, -capsule.size.y / 2.0)
	_update_label(delta)

# Nama ruangan memudar masuk/keluar mengikuti tombol Label
func _update_label(delta: float):
	var want = labels_on and is_visible_in_tree() and not capsule.visible
	label_alpha = move_toward(label_alpha, 1.0 if want else 0.0, delta * 5.0)
	if label_alpha <= 0.01:
		label.visible = false
		return
	var cam = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(label.global_position):
		label.visible = false
		return
	label.visible = true
	label.modulate.a = label_alpha

func _on_input_event(_camera, event, _pos, _normal, _shape_idx):
	var is_touch = event is InputEventScreenTouch
	var is_mouse = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if not (is_touch or is_mouse):
		return
	if event.pressed:
		pressing = true
		press_pos = event.position
	elif pressing:
		pressing = false
		# Hanya dianggap ketukan kalau jari hampir tidak bergeser
		if event.position.distance_to(press_pos) <= TAP_MAX_MOVE:
			# Beri tahu kamera bahwa ketukan ini mengenai pin (bukan area kosong)
			last_tap_msec = Time.get_ticks_msec()
			_trigger_click()

func _trigger_click():
	var panel = get_node_or_null("/root/InfoPanelUI")
	# Pin yang sama diketuk lagi saat panel masih terbuka: abaikan
	if capsule.visible and panel and panel.is_open():
		return
	_dismiss_hint()
	get_tree().call_group("markers", "hide_label")
	cap_label.text = room_title
	capsule.reset_size()
	capsule.visible = true
	set_highlight(true)
	if panel:
		panel.show_info(room_title, room_description, photo_paths, get_floor_number())

func hide_label():
	capsule.visible = false
	if is_highlighted:
		set_highlight(false)

func set_highlight(on: bool):
	is_highlighted = on
	if hl_tween:
		hl_tween.kill()
	hl_tween = create_tween().set_parallel(true)
	hl_tween.set_trans(Tween.TRANS_BACK if on else Tween.TRANS_CUBIC)
	hl_tween.set_ease(Tween.EASE_OUT)
	var s = Vector3.ONE * (highlight_scale if on else 1.0)
	hl_tween.tween_property(pin_mesh, "scale", s, 0.35)
	for i in pin_mats.size():
		var target = highlight_color if on else base_colors[i]
		hl_tween.tween_property(pin_mats[i], "albedo_color", target, 0.3)
		hl_tween.tween_property(pin_mats[i], "emission_energy_multiplier", 1.0 if on else 0.0, 0.3)

func get_floor_number() -> int:
	return int(get_parent().name.replace("Lantai", ""))

# ---------- Tombol Label (dibuat sekali oleh pin pertama) ----------
func _make_toggle():
	if is_instance_valid(toggle_node):
		return
	toggle_node = LabelToggle.new()
	get_tree().root.add_child.call_deferred(toggle_node)

# ---------- Petunjuk di layar awal ----------
func _make_hint():
	if hint_dismissed or is_instance_valid(hint_layer):
		return
	hint_layer = CanvasLayer.new()
	hint_layer.layer = 4
	hint_panel = PanelContainer.new()
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.anchor_left = 0.5
	hint_panel.anchor_right = 0.5
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint_panel.offset_top = -180.0
	hint_panel.offset_bottom = -180.0
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.65)
	sb.set_corner_radius_all(40)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	hint_panel.add_theme_stylebox_override("panel", sb)
	var l = Label.new()
	l.text = "Ketuk pin untuk melihat ruangan"
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", Color.WHITE)
	hint_panel.add_child(l)
	hint_panel.modulate.a = 0.0
	hint_layer.add_child(hint_panel)
	get_tree().root.add_child.call_deferred(hint_layer)
	hint_tween = create_tween()
	hint_tween.tween_interval(1.0)
	hint_tween.tween_property(hint_panel, "modulate:a", 1.0, 0.5)

func _dismiss_hint():
	if hint_dismissed:
		return
	hint_dismissed = true
	if hint_tween and hint_tween.is_valid():
		hint_tween.kill()
	if is_instance_valid(hint_panel):
		var tw = create_tween()
		tw.tween_property(hint_panel, "modulate:a", 0.0, 0.3)
		tw.tween_callback(_free_hint)

func _free_hint():
	if is_instance_valid(hint_layer):
		hint_layer.queue_free()

func _build_capsule():
	var layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	capsule = PanelContainer.new()
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.set_corner_radius_all(30)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_size = 6
	sb.shadow_color = Color(0, 0, 0, 0.25)
	capsule.add_theme_stylebox_override("panel", sb)
	capsule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_label = Label.new()
	cap_label.text = room_title
	cap_label.add_theme_font_size_override("font_size", 32)
	cap_label.add_theme_color_override("font_color", Color("#222222"))
	capsule.add_child(cap_label)
	capsule.visible = false
	layer.add_child(capsule)
