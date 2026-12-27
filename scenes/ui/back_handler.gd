extends Node

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Tombol Back Android tidak langsung keluar aplikasi, ditangani di sini
	get_tree().quit_on_go_back = false

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not _close_top():
			get_tree().quit()

# Hanya untuk uji coba di PC: tombol Esc menutup lapisan yang terbuka
func _unhandled_key_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_close_top()

# Menutup satu lapisan paling atas. Mengembalikan true kalau ada yang ditutup.
func _close_top() -> bool:
	var root = get_tree().root
	var info = root.get_node_or_null("InfoPanelUI")

	# 1. Denah layar penuh
	if info:
		var v = info.get("viewer")
		if v and is_instance_valid(v) and v.is_open:
			v.close()
			return true

	# 2. Panel pencarian
	var sp = root.get_node_or_null("SearchPanel")
	if sp and sp.visible:
		sp.close()
		return true

	# 3. Pop up panduan
	var gb = root.get_node_or_null("GuideButton")
	if gb and gb.is_open:
		gb.close()
		return true

	# 4. Panel info ruangan dan pin yang terpilih
	if info and info.is_open():
		info.hide_info()
		get_tree().call_group("markers", "hide_label")
		return true
	for m in get_tree().get_nodes_in_group("markers"):
		var cap = m.get("capsule")
		if cap and cap.visible:
			get_tree().call_group("markers", "hide_label")
			return true

	return false
