extends Control
class_name DenahPin

# Pin penanda ruangan di denah. Titik (0, 0) = ujung bawah pin.
var t: float = 0.0
var lift: float = 14.0   # ujung pin sedikit di atas pusat tulisan ruangan

func _ready():
	visibility_changed.connect(_on_vis)
	_on_vis()

func _on_vis():
	set_process(is_visible_in_tree())

func _process(delta):
	t += delta
	queue_redraw()

func _draw():
	# Cincin berdenyut di tengah tulisan ruangan
	var k = fmod(t, 1.4) / 1.4
	draw_circle(Vector2(0, lift), 12.0 + 30.0 * k, Color(0.91, 0.38, 0.11, 0.32 * (1.0 - k)))
	# Bayangan kecil di bawah pin
	draw_circle(Vector2(0, 0), 7.0, Color(0, 0, 0, 0.22))
	# Pin melompat pelan
	var b = -abs(sin(t * 3.0)) * 8.0
	var r = 20.0
	var hc = Vector2(0, b - 46.0)
	# Garis tepi putih supaya jelas di atas gambar
	draw_colored_polygon(PackedVector2Array([
		hc + Vector2(-(r + 4.0) * 0.9, (r + 4.0) * 0.45),
		Vector2(0, b + 5.0),
		hc + Vector2((r + 4.0) * 0.9, (r + 4.0) * 0.45)]), Color.WHITE)
	draw_circle(hc, r + 4.0, Color.WHITE)
	# Badan pin oranye
	draw_colored_polygon(PackedVector2Array([
		hc + Vector2(-r * 0.9, r * 0.45),
		Vector2(0, b),
		hc + Vector2(r * 0.9, r * 0.45)]), Color("#E8601C"))
	draw_circle(hc, r, Color("#E8601C"))
	draw_circle(hc, r * 0.4, Color.WHITE)
