extends Node3D
class_name CameraRig

@onready var camera: Camera3D = $Camera3D

var rotation_x: float = -16.9
var rotation_y: float = 0.0
var target_rotation_x: float = -16.9
var target_rotation_y: float = 0.0

var zoom_distance: float = 427.7
var target_zoom: float = 427.7
var min_zoom: float = 250.0   # dulu 150, dinaikkan supaya tidak masuk ke gedung
var max_zoom: float = 700.0

# Sudut kamera. Negatif = melihat dari atas. -3 = tidak bisa turun ke bawah gedung
var min_rotation_x: float = -85.0
var max_rotation_x: float = -3.0
var smooth_speed: float = 10.0

var target_position: Vector3 = Vector3.ZERO
var pan_limit: float = 600.0
var min_pan_y: float = 0.0     # batas bawah titik fokus (lantai dasar)
var max_pan_y: float = 500.0   # batas atas titik fokus
var pan_speed_mult: float = 1.0  # naikkan kalau geser terasa kurang cepat

var rotate_sensitivity: float = 180.0

var rotation_velocity: Vector2 = Vector2.ZERO
var pan_velocity: Vector3 = Vector3.ZERO
var friction: float = 4.0

var touch_points: Dictionary = {}
var last_drag_pos: Vector2
var last_pinch_distance: float = -1.0
var last_pinch_center: Vector2
var is_pinching: bool = false

# BARU: true setelah 2 jari dipakai, sampai semua jari diangkat
var multi_used: bool = false

# Sentuhan/klik yang dimulai di atas UI, diabaikan oleh kamera
var blocked_touches: Dictionary = {}
var mouse_blocked: bool = false

# BARU: posisi awal untuk tombol rumah
var home_position: Vector3
var home_zoom: float
var home_rot_x: float

func _ready():
	target_position = position
	home_position = position
	home_zoom = target_zoom
	home_rot_x = target_rotation_x

func _is_over_ui(pos: Vector2) -> bool:
	for n in get_tree().get_nodes_in_group("blocks_camera"):
		if n.has_method("blocks_point") and n.blocks_point(pos):
			return true
	return false

func _clamp_target():
	target_position.x = clamp(target_position.x, -pan_limit, pan_limit)
	target_position.y = clamp(target_position.y, min_pan_y, max_pan_y)
	target_position.z = clamp(target_position.z, -pan_limit, pan_limit)

# Geser kamera mengikuti jari (1 piksel jari = 1 piksel gedung)
func _pan_by_pixels(delta_px: Vector2):
	var vp_h = get_viewport().get_visible_rect().size.y
	var per_px = 2.0 * target_zoom * tan(deg_to_rad(camera.fov) * 0.5) / vp_h
	per_px *= pan_speed_mult
	var right_dir = global_transform.basis.x
	var up_dir = global_transform.basis.y
	var move = (-right_dir * delta_px.x + up_dir * delta_px.y) * per_px
	target_position += move
	pan_velocity = move
	_clamp_target()

func _input(event):
	# BARU: abaikan klik mouse hasil salinan sentuhan, yang dipakai sentuhan aslinya
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return

	# --- TOUCH (Android) ---
	if event is InputEventScreenTouch:
		if event.pressed:
			if _is_over_ui(event.position):
				blocked_touches[event.index] = true
				return
			if touch_points.is_empty():
				multi_used = false
			touch_points[event.index] = event.position
			rotation_velocity = Vector2.ZERO
			pan_velocity = Vector3.ZERO
			if touch_points.size() == 1:
				last_drag_pos = event.position
			elif touch_points.size() >= 2:
				multi_used = true
				_start_pinch()
		else:
			if blocked_touches.has(event.index):
				blocked_touches.erase(event.index)
				return
			touch_points.erase(event.index)
			is_pinching = false
			last_pinch_distance = -1.0
			if touch_points.size() == 1:
				last_drag_pos = touch_points.values()[0]
			elif touch_points.is_empty():
				multi_used = false

	elif event is InputEventScreenDrag:
		if blocked_touches.has(event.index):
			return
		touch_points[event.index] = event.position
		if touch_points.size() == 1:
			if not multi_used:
				_handle_rotate(event.position)
		elif touch_points.size() >= 2:
			if not is_pinching:
				_start_pinch()
			_handle_pinch()

	# --- MOUSE (Editor / PC testing, gaya Blender) ---
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				mouse_blocked = _is_over_ui(event.position)
			else:
				mouse_blocked = false
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if not _is_over_ui(event.position):
				target_zoom = clamp(target_zoom * 0.9, min_zoom, max_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if not _is_over_ui(event.position):
				target_zoom = clamp(target_zoom * 1.1, min_zoom, max_zoom)

	elif event is InputEventMouseMotion:
		if mouse_blocked:
			return
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var viewport_size = get_viewport().get_visible_rect().size
			var dx = (event.relative.x / viewport_size.x) * rotate_sensitivity
			var dy = (event.relative.y / viewport_size.y) * rotate_sensitivity
			target_rotation_y -= dx
			target_rotation_x = clamp(target_rotation_x - dy, min_rotation_x, max_rotation_x)
			rotation_velocity = Vector2(-dx, -dy)
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			_pan_by_pixels(event.relative)

func _handle_rotate(new_pos: Vector2):
	var delta = new_pos - last_drag_pos
	var viewport_size = get_viewport().get_visible_rect().size
	var dx = (delta.x / viewport_size.x) * rotate_sensitivity
	var dy = (delta.y / viewport_size.y) * rotate_sensitivity
	target_rotation_y -= dx
	target_rotation_x = clamp(target_rotation_x - dy, min_rotation_x, max_rotation_x)
	rotation_velocity = Vector2(-dx, -dy)
	last_drag_pos = new_pos

func _start_pinch():
	is_pinching = true
	var points = touch_points.values()
	if points.size() < 2:
		return
	last_pinch_distance = points[0].distance_to(points[1])
	last_pinch_center = (points[0] + points[1]) / 2.0

func _handle_pinch():
	var points = touch_points.values()
	if points.size() < 2:
		return
	var current_distance = points[0].distance_to(points[1])
	var current_center = (points[0] + points[1]) / 2.0

	if last_pinch_distance > 10.0:
		var zoom_factor = clamp(current_distance / last_pinch_distance, 0.5, 2.0)
		target_zoom = clamp(target_zoom / zoom_factor, min_zoom, max_zoom)
		_pan_by_pixels(current_center - last_pinch_center)

	last_pinch_distance = current_distance
	last_pinch_center = current_center

func _process(delta):
	if touch_points.is_empty() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		if rotation_velocity.length() > 0.01:
			target_rotation_y += rotation_velocity.x
			target_rotation_x = clamp(target_rotation_x + rotation_velocity.y, min_rotation_x, max_rotation_x)
			rotation_velocity = rotation_velocity.lerp(Vector2.ZERO, delta * friction)
		else:
			rotation_velocity = Vector2.ZERO

		if pan_velocity.length() > 0.01:
			target_position += pan_velocity
			_clamp_target()
			pan_velocity = pan_velocity.lerp(Vector3.ZERO, delta * friction)
		else:
			pan_velocity = Vector3.ZERO

	rotation_x = lerp(rotation_x, target_rotation_x, delta * smooth_speed)
	rotation_y = lerp(rotation_y, target_rotation_y, delta * smooth_speed)
	zoom_distance = lerp(zoom_distance, target_zoom, delta * smooth_speed)
	position = position.lerp(target_position, delta * smooth_speed)

	rotation_degrees.x = rotation_x
	rotation_degrees.y = rotation_y
	camera.position.z = zoom_distance

func focus_floor(floor_y: float):
	target_position.y = clamp(floor_y, min_pan_y, max_pan_y)

func focus_point(p: Vector3):
	target_position = p
	_clamp_target()
	target_zoom = clamp(min(target_zoom, 300.0), min_zoom, max_zoom)

# BARU: kembali ke posisi awal (dipanggil tombol rumah)
func reset_view():
	rotation_velocity = Vector2.ZERO
	pan_velocity = Vector3.ZERO
	# Putar lewat jalur terdekat, bukan muter berkali-kali
	target_rotation_y = round(target_rotation_y / 360.0) * 360.0
	target_rotation_x = home_rot_x
	target_zoom = home_zoom
	target_position = home_position
