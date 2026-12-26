extends Control

@onready var fab_button: TextureButton = $FabButton
@onready var options_panel_bg: Control = $OptionsPanelBg
@onready var btn1: TextureButton = $OptionsPanelBg/OptionsPanel/Btn1
@onready var btn2: TextureButton = $OptionsPanelBg/OptionsPanel/Btn2
@onready var btn3: TextureButton = $OptionsPanelBg/OptionsPanel/Btn3
@onready var btn_search: TextureButton = $OptionsPanelBg/OptionsPanel/BtnSearch

var is_open: bool = false
var open_x: float = 26.0
var closed_x: float = 176.0
var tween: Tween

func _ready():
	add_to_group("blocks_camera")

	move_child(fab_button, get_child_count() - 1)
	options_panel_bg.position.x = closed_x
	options_panel_bg.modulate.a = 0.0
	options_panel_bg.visible = false
	fab_button.pressed.connect(_toggle_menu)
	fab_button.resized.connect(_update_pivot)
	_update_pivot.call_deferred()

	btn1.pressed.connect(_select_floor.bind(1))
	btn2.pressed.connect(_select_floor.bind(2))
	btn3.pressed.connect(_select_floor.bind(3))
	btn_search.pressed.connect(_open_search)

	# Area klik hanya di bagian icon (bukan seluruh kotak gambar)
	for b in [fab_button, btn1, btn2, btn3, btn_search]:
		_apply_click_mask(b)

# Dipanggil kamera: apakah titik sentuh ini ada di atas UI menu?
func blocks_point(pos: Vector2) -> bool:
	if fab_button.get_global_rect().has_point(pos):
		return true
	if options_panel_bg.visible and options_panel_bg.get_global_rect().has_point(pos):
		return true
	return false

func _apply_click_mask(btn: TextureButton):
	var tex = btn.texture_normal
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	var mask := BitMap.new()
	mask.create_from_image_alpha(img, 0.5)
	btn.texture_click_mask = mask

func _update_pivot():
	fab_button.pivot_offset = fab_button.size / 2.0

func _select_floor(floor_number: int):
	get_tree().call_group("floor_manager", "switch_floor", floor_number)

func _open_search():
	if has_node("/root/SearchPanel"):
		get_node("/root/SearchPanel").open()

func _toggle_menu():
	is_open = not is_open
	if tween:
		tween.kill()
	tween = create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	if is_open:
		options_panel_bg.visible = true
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(fab_button, "rotation_degrees", 45.0, 0.3)
		tween.tween_property(options_panel_bg, "position:x", open_x, 0.35)
		tween.tween_property(options_panel_bg, "modulate:a", 1.0, 0.25)
	else:
		tween.set_ease(Tween.EASE_IN)
		tween.tween_property(fab_button, "rotation_degrees", 0.0, 0.25)
		tween.tween_property(options_panel_bg, "position:x", closed_x, 0.25)
		tween.tween_property(options_panel_bg, "modulate:a", 0.0, 0.2)
		tween.chain().tween_callback(func(): options_panel_bg.visible = false)

func close_menu():
	if is_open:
		_toggle_menu()
