extends Control

func _ready():
	modulate.a = 0
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.5)  # fade in
	await get_tree().create_timer(1.5).timeout
	var tween2 = create_tween()
	tween2.tween_property(self, "modulate:a", 0.0, 0.5)  # fade out
	await tween2.finished
	get_tree().change_scene_to_file("res://scenes/main.tscn")
