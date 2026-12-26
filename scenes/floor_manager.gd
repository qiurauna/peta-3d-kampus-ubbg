extends Node

@onready var lantai1: Node3D = $"../Markers/Lantai1"
@onready var lantai2: Node3D = $"../Markers/Lantai2"
@onready var lantai3: Node3D = $"../Markers/Lantai3"
@onready var camera_rig: Node3D = $"../CameraRig"

var floors: Array
var current_floor: int = 1
var floor_heights: Array = [0.0, 60.0, 120.0]

func _ready():
	add_to_group("floor_manager")
	floors = [lantai1, lantai2, lantai3]
	for i in floors.size():
		floors[i].visible = (i == 0)

func switch_floor(floor_number: int):
	if floor_number == current_floor:
		return
	current_floor = floor_number
	get_tree().call_group("markers", "hide_label")
	if has_node("/root/InfoPanelUI"):
		get_node("/root/InfoPanelUI").hide_info()
	for i in floors.size():
		_animate_floor(floors[i], i + 1 == floor_number)
	if camera_rig.has_method("focus_floor"):
		camera_rig.focus_floor(floor_heights[floor_number - 1])

func _animate_floor(floor_node: Node3D, show_it: bool):
	if show_it:
		floor_node.visible = true
		floor_node.scale = Vector3(0.85, 0.85, 0.85)
		var tween = create_tween()
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_BACK)
		tween.tween_property(floor_node, "scale", Vector3.ONE, 0.35)
	else:
		var tween = create_tween()
		tween.tween_property(floor_node, "scale", Vector3(0.85, 0.85, 0.85), 0.2)
		tween.tween_callback(func(): floor_node.visible = false)  
