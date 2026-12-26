extends HBoxContainer

@onready var btn1: Button = $BtnLantai1
@onready var btn2: Button = $BtnLantai2
@onready var btn3: Button = $BtnLantai3

func _ready() -> void:
	btn1.pressed.connect(func(): _switch(1))
	btn2.pressed.connect(func(): _switch(2))
	btn3.pressed.connect(func(): _switch(3))
	_update_active(1)

func _switch(floor_num: int) -> void:
	print("Tombol Lantai ", floor_num, " diklik")
	var fm = get_tree().get_first_node_in_group("floor_manager")
	if fm == null:
		print("ERROR: FloorManager tidak ditemukan di grup 'floor_manager'")
		return
	fm.switch_floor(floor_num)
	_update_active(floor_num)

func _update_active(floor_num: int) -> void:
	btn1.modulate = Color.WHITE if floor_num == 1 else Color(0.6, 0.6, 0.6)
	btn2.modulate = Color.WHITE if floor_num == 2 else Color(0.6, 0.6, 0.6)
	btn3.modulate = Color.WHITE if floor_num == 3 else Color(0.6, 0.6, 0.6)
