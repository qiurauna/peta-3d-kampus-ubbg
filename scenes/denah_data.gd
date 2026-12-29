class_name DenahData

# Titik ruangan di denah. Koordinat dalam kanvas 1024 x 768 (ukuran gambar denah).
# Judul pin dicocokkan dengan kata kunci (huruf besar-kecil tidak berpengaruh).
# Kalau beberapa kata kunci cocok, yang paling panjang dipakai.
# Format tiap baris: [["kata kunci", ...], Vector2(x, y)]
const ROOMS := {
	1: [
		[["lab riset"], Vector2(97, 159)],
		[["k3"], Vector2(340, 155)],
		[["hmp"], Vector2(632, 162)],
		[["prodi ipa"], Vector2(866, 162)],
		[["bimbingan mahasiswa"], Vector2(76, 220)],
		[["mbkm"], Vector2(256, 227)],
		[["ruang bimbingan"], Vector2(665, 221)],
		[["bimbingan konseling", "konseling"], Vector2(818, 245)],
		[["humas"], Vector2(421, 316)],
		[["kepegawaian"], Vector2(412, 440)],
		[["upt pengembangan bahasa asing"], Vector2(428, 539)],
		[["matematika"], Vector2(50, 450)],
		[["penjaskes"], Vector2(147, 450)],
		[["paud"], Vector2(242, 450)],
		[["indonesia"], Vector2(338, 450)],
		[["pgsd"], Vector2(638, 450)],
		[["inggris"], Vector2(732, 450)],
		[["mushol"], Vector2(865, 450)],
	],
	2: [
		[["ketua yayasan"], Vector2(342, 232)],
		[["warek ii"], Vector2(583, 226)],
		[["warek i"], Vector2(583, 542)],
		[["lobi rektor"], Vector2(680, 238)],
		[["sekretaris"], Vector2(845, 248)],
		[["pembina yayasan"], Vector2(947, 248)],
		[["lppm"], Vector2(235, 333)],
		[["wakil dekan ii"], Vector2(326, 398)],
		[["wakil dekan i"], Vector2(323, 327)],
		[["rapat senat"], Vector2(442, 505)],
		[["ruang dekan"], Vector2(586, 362)],
		[["dekan fstik", "ruang dekan fstik"], Vector2(748, 361)],
		[["lpm"], Vector2(673, 361)],
		[["ruang rektor", "rektor"], Vector2(845, 361)],
	],
	3: [
		[["persiapan pentas"], Vector2(98, 258)],
		[["aula"], Vector2(938, 266)],
		[["plenary"], Vector2(512, 393)],
		[["control room"], Vector2(839, 429)],
	],
}

static func image_path(floor_number: int) -> String:
	for ext in ["jpeg", "jpg", "png"]:
		var p = "res://photos/denah/denah_lantai%d.%s" % [floor_number, ext]
		if ResourceLoader.exists(p):
			return p
	return ""

# Mengembalikan Vector2(-1, -1) kalau ruangan tidak ditemukan di denah
static func find_pos(floor_number: int, title: String) -> Vector2:
	if not ROOMS.has(floor_number):
		return Vector2(-1, -1)
	var t = title.to_lower()
	var best_len = 0
	var best = Vector2(-1, -1)
	for entry in ROOMS[floor_number]:
		for kw in entry[0]:
			if t.contains(kw) and kw.length() > best_len:
				best_len = kw.length()
				best = entry[1]
	return best
